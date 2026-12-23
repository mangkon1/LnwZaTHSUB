# lp-mt.ps1 - bulk machine-translation helper for the language packs (worklist -> 3-level Thai chunk TSV).
# ASCII only, PowerShell 5.1, no BOM.
#
# Input : local worklist TSV  table<TAB>0xHASH<TAB>english   (made by lp-worklist.ps1; scratch only)
# Output: chunk TSV           table<TAB>0xHASH<TAB>L1<TAB>L2<TAB>L3   (UTF-8 no BOM, LF, ready for merge)
#
# How it works
#   - Lines are sent in small batches to a keyless OpenAI-compatible chat endpoint
#     (default https://text.pollinations.ai/openai, anonymous tier, no API key) with a Thai
#     localization system prompt + translation\glossary_subs.tsv (tone ladder).
#   - Every returned row is validated (3 filled levels, Thai script, no Latin letters / CJK, no tabs
#     or line breaks, markup tokens preserved, radio numbers kept, tone sanity: L3 no profanity,
#     L2 no heaviest profanity). Accepted rows are appended to -Out; rejected rows go to
#     <Out>.rejected.tsv (reason + text) and stay untranslated for a later pass.
#   - -Out doubles as the resume state: keys already present there are skipped, so the same command
#     can simply be started again after a stop, or sliced with -Start / -MaxLines / several shards.
#   - Transient HTTP 402/429/5xx/timeouts are retried with backoff. Batch size 10-14 keeps the answer
#     under the anonymous 1500-token completion cap; larger batches truncate (finish_reason=length).
#   - -Engine typhoon switches to a local Ollama model (default http://127.0.0.1:11434/v1/chat/completions,
#     scb10x/typhoon-translate1.5-4b): one plain-text request per tone level per line, rules come from
#     -RulesFile (local scratch TSV: level<TAB>rules, newlines written as \n). Same checker and output.
#   - -Levels L1 (or L2, L3, or a comma list) restricts the typhoon engine to those levels: only those
#     columns are requested, checked and filled, the other columns stay empty for a later pass.
#     -L1StrictProfanity adds a fidelity check on L1: when the English source contains a swear word the
#     Thai L1 line must contain real Thai profanity (no softened euphemism), else reason 'prof-L1'.
#   - -Engine google sends each batch of unique lines to Google Cloud Translation v2 (NMT) in one
#     request; it needs an API key from the env var GOOGLE_TRANSLATE_API_KEY or -GoogleKeyFile <local
#     file> (never commit it; -GoogleKey exists for one-off use). One level per run (-Levels L1/L2/L3);
#     the same checker validates every line and rejects go to <Out>.rejected.tsv as usual.
#   - -Engine hybrid = google first for the whole batch, then every line that fails the checker
#     (prof-L1, token, latin, ...) is translated again with the local typhoon engine in the same run,
#     so the accepted rows still obey the full L1 rules (needs -RulesFile).
#
# All files written or read here contain original game text or translations: keep them under a local
# scratch folder (e.g. D:\tmp\...), never inside this repository.
#
# Example:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-mt.ps1 `
#       -Worklist D:\tmp\wl.tsv -Out D:\tmp\chunk_01.tsv -BatchSize 12 -MaxLines 120
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-mt.ps1 `
#       -Worklist D:\tmp\wl.tsv -Out D:\tmp\chunk_01.tsv -Engine typhoon -RulesFile D:\tmp\rules.tsv
param(
    [Parameter(Mandatory = $true)][string]$Worklist,
    [Parameter(Mandatory = $true)][string]$Out,
    [ValidateSet('chat', 'typhoon', 'google', 'hybrid')][string]$Engine = 'chat',
    [string]$RulesFile = '',
    [string]$GlossaryFile = '',
    [string]$Endpoint = '',
    [string]$Model = '',
    [string]$GoogleKey = '',
    [string]$GoogleKeyFile = '',
    [string]$GoogleEndpoint = '',
    [string]$TmFile = '',
    [int]$BatchSize = 10,
    [int]$MaxLines = 0,
    [int]$Start = 0,
    [int]$MaxRetries = 5,
    [int]$TimeoutSec = 150,
    [int]$RetryDelaySec = 5,
    [int]$PaceMs = 400,
    [int]$MaxTokens = 1500,
    [double]$Temp = 0.25,
    [int]$MaxRounds = 2,
    [string]$Levels = 'all',
    [switch]$L1StrictProfanity,
    [switch]$NoGlossary
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lp-lib.ps1')
$enc = New-Object System.Text.UTF8Encoding($false)

if (-not $Levels -or $Levels -eq 'all') { $Levels = 'L1,L2,L3' }
$script:selLevels = @()
foreach ($lv in ($Levels -split ',')) {
    $u = $lv.Trim().ToUpper()
    if ($u -eq 'L1' -or $u -eq 'L2' -or $u -eq 'L3') { if ($script:selLevels -notcontains $u) { $script:selLevels += $u } }
}
if ($script:selLevels.Count -eq 0) { throw ("bad Levels '" + $Levels + "' (use all or a list of L1,L2,L3)") }
$script:strictL1Prof = [bool]$L1StrictProfanity

# Optional translation memory (local file, never in git): english<TAB>thai L1, one pair per line.
# Only used for a single-level L1 run. Identical english text is reused when it still passes the checker.
$script:tm = $null
if ($TmFile -and $script:selLevels.Count -eq 1 -and $script:selLevels[0] -eq 'L1') {
    if (-not (Test-Path -LiteralPath $TmFile)) { throw ("Tm file not found: " + $TmFile) }
    $tmMap = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
    foreach ($raw in [IO.File]::ReadAllLines($TmFile, $enc)) {
        $ln = $raw.TrimEnd("`r")
        if ($ln.Length -eq 0) { continue }
        $p = $ln.Split("`t")
        if ($p.Length -lt 2) { continue }
        $tk = $p[0].Trim()
        $tv = $p[1].Trim()
        if (-not $tk -or -not $tv) { continue }
        if (-not $tmMap.ContainsKey($tk)) { $tmMap[$tk] = $tv }
    }
    $script:tm = $tmMap
}

if (-not (Test-Path -LiteralPath $Worklist)) { throw ("Worklist not found: " + $Worklist) }
$usesTyphoon = ($Engine -eq 'typhoon' -or $Engine -eq 'hybrid')
$usesGoogle = ($Engine -eq 'google' -or $Engine -eq 'hybrid')
$maxBatch = 30
if ($usesGoogle) { $maxBatch = 128 }
if ($BatchSize -lt 1 -or $BatchSize -gt $maxBatch) { throw ("BatchSize must be 1.." + $maxBatch) }
if ($usesGoogle -and -not $PSBoundParameters.ContainsKey('BatchSize')) { $BatchSize = 100 }
if ($usesGoogle -and $script:selLevels.Count -ne 1) { throw 'google/hybrid engine translates one level per run: pass -Levels L1 (or L2 / L3)' }
if (-not $GlossaryFile) { $GlossaryFile = Join-Path (Join-Path (Split-Path -Parent $PSScriptRoot) 'translation') 'glossary_subs.tsv' }
if ($usesGoogle) {
    if (-not $GoogleKey) { $GoogleKey = [Environment]::GetEnvironmentVariable('GOOGLE_TRANSLATE_API_KEY') }
    if (-not $GoogleKey -and $GoogleKeyFile) {
        if (-not (Test-Path -LiteralPath $GoogleKeyFile)) { throw ("Google key file not found: " + $GoogleKeyFile) }
        $GoogleKey = ([IO.File]::ReadAllText($GoogleKeyFile)).Trim()
    }
    if (-not $GoogleKey) { throw 'Google engine needs an API key: set env GOOGLE_TRANSLATE_API_KEY or pass -GoogleKeyFile <local file> (keep it out of git)' }
    $script:googleKey = $GoogleKey
    if (-not $GoogleEndpoint) { $GoogleEndpoint = 'https://translation.googleapis.com/language/translate/v2' }
    $script:googleUrl = $GoogleEndpoint + '?key=' + [Uri]::EscapeDataString($GoogleKey)
}
if ($usesTyphoon) {
    if (-not $Endpoint) { $Endpoint = 'http://127.0.0.1:11434/v1/chat/completions' }
    if (-not $Model) { $Model = 'scb10x/typhoon-translate1.5-4b' }
    if (-not $RulesFile) { throw 'RulesFile is required for -Engine typhoon (level<TAB>rules TSV, newlines written as \n)' }
    if (-not (Test-Path -LiteralPath $RulesFile)) { throw ("Rules file not found: " + $RulesFile) }
} elseif (-not $usesGoogle) {
    if (-not $Endpoint) { $Endpoint = 'https://text.pollinations.ai/openai' }
    if (-not $Model) { $Model = 'openai' }
}

# --- prompt ---------------------------------------------------------------------------------------
$glossaryText = ''
if (-not $NoGlossary -and $Engine -eq 'chat') {
    if (-not (Test-Path -LiteralPath $GlossaryFile)) { throw ("Glossary not found: " + $GlossaryFile) }
    $glossaryText = [IO.File]::ReadAllText($GlossaryFile, $enc)
}
# Thai prompt rules for the local engine stay in a local scratch TSV (never in the repo): level<TAB>rules.
$tyRules = @{}
if ($usesTyphoon) {
    foreach ($ln in [IO.File]::ReadAllLines($RulesFile, $enc)) {
        if (-not $ln.Trim() -or $ln.StartsWith('level')) { continue }
        $p = $ln.Split("`t")
        if ($p.Length -lt 2) { continue }
        $tyRules[$p[0]] = $p[1].Replace('\n', "`n")
    }
    foreach ($k in $script:selLevels) { if (-not $tyRules.ContainsKey($k)) { throw ("Rules file missing level " + $k) } }
}

$sys = @"
You are a Thai localization translator for a crime-action video game's spoken dialogue (police radio calls, phone calls, threats, banter, topic titles).
Translate every English line into Thai THREE times, one per tone level, following the tone ladder glossary below.

TONE LADDER (term, L1 raw, L2 everyday, L3 polite):
$glossaryText

LEVEL RULES:
- L1: raw spoken Thai; keep every swear word and insult at full force, exactly as strong as the source; blunt pronouns when the speaker is rough; no polite particles.
- L2: everyday Thai; same meaning and attitude, replace the heaviest profanity with milder everyday words; plain pronouns; no polite particles.
- L3: polite Thai; NO profanity and NO insults at all; soft polite wording; polite pronouns; every L3 line must sound polite.
- Always translate every line, including short phrases, questions, exclamations and slang. NEVER copy English words into the Thai fields.
- Translate the meaning idiomatically like a game subtitle, not word for word. Keep it short.
- Keep numbers (radio call signs like 771) as digits. Never use Latin letters; names must be Thai transliteration only.
- Use only Thai script and normal punctuation. No tabs, no line breaks, no markdown, no commentary.
- Only when a line has no words at all (pure symbols or digits), keep those symbols in all three levels.

OUTPUT: reply with ONLY a JSON array of objects, one object per input item with the same "i" index:
[{"i":1,"l1":"...","l2":"...","l3":"..."},{"i":2,"l1":"...","l2":"...","l3":"..."}]
"@

# --- worklist / resume state ----------------------------------------------------------------------
$wlRows = New-Object System.Collections.ArrayList
$lineNo = 0
foreach ($raw in [IO.File]::ReadAllLines($Worklist, $enc)) {
    $lineNo++
    $ln = $raw.TrimEnd("`r")
    if ($ln.Length -eq 0 -or $ln.StartsWith('#')) { continue }
    $p = $ln.Split("`t")
    if ($p.Length -lt 3) { throw ("{0}:{1}: expected table, hash, english" -f $Worklist, $lineNo) }
    $tbl = $p[0].Trim()
    if ($tbl -notmatch $script:LpTableRx) { throw ("{0}:{1}: bad table '{2}'" -f $Worklist, $lineNo, $tbl) }
    $hx = ConvertTo-LpNormHash $p[1]
    if ($hx -notmatch $script:LpHashRx) { throw ("{0}:{1}: bad hash '{2}'" -f $Worklist, $lineNo, $p[1]) }
    $en = (($p[2..($p.Length - 1)]) -join ' ').Trim()
    if (-not $en) { continue }
    [void]$wlRows.Add([pscustomobject]@{ Table = $tbl; Hash = $hx; En = $en; Key = ($tbl + '/' + $hx) })
}

$done = New-Object 'System.Collections.Generic.HashSet[string]'
if (Test-Path -LiteralPath $Out) {
    foreach ($raw in [IO.File]::ReadAllLines($Out, $enc)) {
        $ln = $raw.TrimEnd("`r")
        if ($ln.Length -eq 0) { continue }
        $p = $ln.Split("`t")
        if ($p.Length -ge 5) { [void]$done.Add($p[0] + '/' + $p[1]) }
    }
}
$pending = New-Object System.Collections.ArrayList
foreach ($r in $wlRows) { if (-not $done.Contains($r.Key)) { [void]$pending.Add($r) } }
if ($Start -gt 0) {
    $trim = New-Object System.Collections.ArrayList
    for ($j = $Start; $j -lt $pending.Count; $j++) { [void]$trim.Add($pending[$j]) }
    $pending = $trim
}
if ($MaxLines -gt 0 -and $pending.Count -gt $MaxLines) {
    $trim = New-Object System.Collections.ArrayList
    for ($j = 0; $j -lt $MaxLines; $j++) { [void]$trim.Add($pending[$j]) }
    $pending = $trim
}
if ($pending.Count -eq 0) { Write-Output ("lp-mt: nothing to do (worklist={0} done={1})" -f $wlRows.Count, $done.Count); exit 0 }

$outDir = Split-Path -Parent $Out
if ($outDir -and -not (Test-Path -LiteralPath $outDir)) { [void](New-Item -ItemType Directory -Path $outDir -Force) }
$rejectPath = $Out + '.rejected.tsv'

# --- validation -----------------------------------------------------------------------------------
$tokRx = '~[^~\s]{1,40}~|\{[^{}\r\n]*\}|\$\w+'
$thaiRx = '[\u0E01-\u0E5B]'
$badScriptRx = '[\u3000-\u9FFF\uAC00-\uD7AF\u1100-\u11FF\u3130-\u318F]'
$latinRx = '[A-Za-z]'
# Brand-safety filter, built from split literals so the raw tokens never appear in the source.
$bannedRx = '(?i)(' + ('g' + 'ta') + '|' + ('grand ' + 'theft') + '|' + ('rock' + 'star') + '|' + ('take' + '-two') + '|' + ('take' + '2') + '|' + ('scar' + 'lett') + '|' + ('leo' + 'nida') + '|' + ('vice ' + 'city') + '|' + ('rage' + '9') + '|' + ('rage ' + '9') + '|' + ('hou' + 'ser') + '|' + ('ben' + 'zies') + ')'
# L3 must not contain heavy profanity / blunt pronouns; L2 must not contain the heaviest two words.
$l3BadRx = '(\u0E40\u0E0A\u0E35\u0E48\u0E22|\u0E40\u0E2B\u0E35\u0E49\u0E22|\u0E41\u0E21\u0E48\u0E07|\u0E2D\u0E35\u0E14\u0E2D\u0E01|\u0E2D\u0E35\u0E42\u0E07\u0E48|\u0E44\u0E2D\u0E49|\u0E01\u0E39|\u0E21\u0E36\u0E07|\u0E27\u0E30)'
$l2BadRx = '(\u0E40\u0E0A\u0E35\u0E48\u0E22|\u0E40\u0E2B\u0E35\u0E49\u0E22)'
# L1 profanity fidelity (opt-in -L1StrictProfanity): source swear word present -> Thai L1 must keep real profanity.
# Thai set: chie/hea/maeng/ee-dok/kuay/sat/sad/yet/ha/teen/dok-thong/rayam/chib-hai/chi-hai/wen.
$enProfRx = '(?i)\b(f+u+c+k\w*|motherfuck\w*|shit\w*|bullshit\w*|bitch\w*|asshole\w*|jackass\w*|dumbass\w*|bastard\w*|goddammit|goddamn\w*|dammit|damn\w*|crap\w*|piss\w*|cunt\w*|dick\w*|prick\w*|whore\w*|slut\w*|douche\w*|wanker\w*|twat\w*|screw\w*|hell)\b'
$thProfRx = '(\u0E40\u0E0A\u0E35\u0E48\u0E22|\u0E40\u0E2B\u0E35\u0E49\u0E22|\u0E41\u0E21\u0E48\u0E07|\u0E2D\u0E35\u0E14\u0E2D\u0E01|\u0E04\u0E27\u0E22|\u0E2A\u0E31\u0E2A|\u0E2A\u0E31\u0E14|\u0E40\u0E22\u0E47\u0E14|\u0E2B\u0E48\u0E32|\u0E15\u0E35\u0E19|\u0E14\u0E2D\u0E01\u0E17\u0E2D\u0E07|\u0E23\u0E30\u0E22\u0E33|\u0E0A\u0E34\u0E1A\u0E2B\u0E32\u0E22|\u0E0A\u0E34\u0E2B\u0E32\u0E22|\u0E40\u0E27\u0E23)'

function Get-MtTokenSig([string]$Text) {
    $list = New-Object System.Collections.ArrayList
    foreach ($m in [regex]::Matches($Text, $tokRx)) { [void]$list.Add($m.Value) }
    if ($list.Count -eq 0) { return '' }
    $arr = $list.ToArray()
    [Array]::Sort($arr, [System.StringComparer]::Ordinal)
    return ($arr -join '|')
}
function Get-MtDigits([string]$Text) {
    $list = New-Object System.Collections.ArrayList
    foreach ($m in [regex]::Matches($Text, '\d{2,}')) { [void]$list.Add($m.Value) }
    if ($list.Count -eq 0) { return '' }
    $arr = $list.ToArray()
    [Array]::Sort($arr, [System.StringComparer]::Ordinal)
    return ($arr -join '|')
}

# Returns '' when the row is good, otherwise a short reason code.
function Test-MtRow([string]$En, [string]$L1, [string]$L2, [string]$L3) {
    if ($En -match '(?i)in spanish\s*:') { return 'spanish-line' }
    $enSig = Get-MtTokenSig $En
    $enDig = Get-MtDigits $En
    $lvText = @{ L1 = $L1; L2 = $L2; L3 = $L3 }
    $lvl = 0
    foreach ($k in @('L1', 'L2', 'L3')) {
        $lvl++
        if ($script:selLevels -notcontains $k) { continue }
        $t = [string]$lvText[$k]
        if (-not $t -or -not $t.Trim()) { return ("empty-L" + $lvl) }
        if ($t -match "[`t`r`n]") { return ("ctrl-L" + $lvl) }
        if ($t -match $latinRx) { return ("latin-L" + $lvl) }
        if ($t -match $badScriptRx) { return ("cjk-L" + $lvl) }
        if ($t -notmatch $thaiRx) { return ("nothai-L" + $lvl) }
        if ($t -match $bannedRx) { return ("banned-L" + $lvl) }
        if ($enSig -cne (Get-MtTokenSig $t)) { return ("token-L" + $lvl) }
        if (($t.Split('~').Length - 1) % 2 -ne 0) { return ("tilde-L" + $lvl) }
        if ($enDig -ne (Get-MtDigits $t)) { return ("digits-L" + $lvl) }
        $maxLen = [int]($En.Length * 4 + 60)
        if ($t.Length -gt $maxLen) { return ("toolong-L" + $lvl) }
    }
    if ($script:strictL1Prof -and ($script:selLevels -contains 'L1') -and ($En -match $enProfRx)) {
        if ($L1 -notmatch $thProfRx) { return 'prof-L1' }
    }
    if (($script:selLevels -contains 'L3') -and $L3 -match $l3BadRx) { return 'tone-L3' }
    if (($script:selLevels -contains 'L2') -and $L2 -match $l2BadRx) { return 'tone-L2' }
    return ''
}

# --- endpoint call --------------------------------------------------------------------------------
function Invoke-MtRequest([object[]]$Rows, [int]$Round) {
    # $Rows: array of objects with En; returns hashtable index(1..n) -> @{ L1; L2; L3 }
    $parts = New-Object System.Collections.ArrayList
    for ($k = 0; $k -lt $Rows.Count; $k++) {
        $enJson = ConvertTo-Json -InputObject ([string]$Rows[$k].En) -Compress
        [void]$parts.Add('[' + ($k + 1) + ',' + $enJson + ']')
    }
    $hint = ''
    if ($Round -gt 1) {
        $hint = "IMPORTANT: a previous attempt was rejected by the checker. Translate every line fully into Thai at ALL three levels; never copy English; L3 must be polite and contain no rude words.`n"
    }
    $user = $hint + "Translate these " + $Rows.Count + " lines. Input JSON array of [index, English]:`n[" + ($parts -join ',') + ']'
    $body = @{
        model       = $Model
        messages    = @(
            @{ role = 'system'; content = $sys },
            @{ role = 'user'; content = $user }
        )
        temperature = $Temp
        max_tokens  = $MaxTokens
    } | ConvertTo-Json -Depth 8 -Compress
    $bytes = [Text.Encoding]::UTF8.GetBytes($body)

    $lastErr = ''
    for ($attempt = 1; $attempt -le $MaxRetries; $attempt++) {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        try {
            $resp = Invoke-WebRequest -Uri $Endpoint -Method Post -ContentType 'application/json; charset=utf-8' -Body $bytes -UseBasicParsing -TimeoutSec $TimeoutSec
            $sw.Stop()
            $jr = $resp.Content | ConvertFrom-Json
            $txt = [string]$jr.choices[0].message.content
            $txt = $txt.Trim()
            if ($txt.StartsWith('```')) {
                $nl = $txt.IndexOf("`n")
                if ($nl -gt 0) { $txt = $txt.Substring($nl + 1) }
                $txt = $txt.Trim()
                if ($txt.EndsWith('```')) { $txt = $txt.Substring(0, $txt.Length - 3).Trim() }
            }
            $s = $txt.IndexOf('['); $e = $txt.LastIndexOf(']')
            if ($s -lt 0 -or $e -le $s) { throw 'no-json-array' }
            $arr = ConvertFrom-Json -InputObject $txt.Substring($s, $e - $s + 1)
            $rmap = @{}
            foreach ($it in @($arr)) {
                if ($null -eq $it) { continue }
                if ($it -is [System.Array]) {
                    if ($it.Length -ge 4) { $rmap[[int]$it[0]] = @{ L1 = [string]$it[1]; L2 = [string]$it[2]; L3 = [string]$it[3] } }
                } else {
                    $ix = $null
                    if ($null -ne $it.i) { $ix = [int]$it.i }
                    elseif ($null -ne $it.index) { $ix = [int]$it.index }
                    if ($null -ne $ix -and $null -ne $it.l1) {
                        $rmap[$ix] = @{ L1 = [string]$it.l1; L2 = [string]$it.l2; L3 = [string]$it.l3 }
                    }
                }
            }
            if ($rmap.Count -eq 0) { throw 'empty-parse' }
            $script:lastModel = [string]$jr.model
            $script:lastFinish = [string]$jr.choices[0].finish_reason
            $script:lastSec = [Math]::Round($sw.Elapsed.TotalSeconds, 1)
            return $rmap
        } catch {
            $sw.Stop()
            $code = 0
            $r = $_.Exception.Response
            if ($r) { try { $code = [int]$r.StatusCode } catch { $code = 0 } }
            $lastErr = ([string]$_.Exception.Message)
            if ($lastErr.Length -gt 120) { $lastErr = $lastErr.Substring(0, 120) }
            if ($attempt -lt $MaxRetries) {
                $wait = $RetryDelaySec * $attempt
                if ($code -eq 402 -or $code -eq 429 -or $code -eq 0 -or $code -ge 500) { $wait = [Math]::Min($wait, 20) }
                Start-Sleep -Seconds $wait
            }
        }
    }
    throw ("request failed: " + $lastErr)
}

# --- local engine request: one tone level of one line, plain-text reply from the model ------------
function Invoke-MtTyphoon([string]$En, [string]$Lvl, [string]$Hint = '') {
    $prompt = $tyRules[$Lvl]
    if ($Hint) { $prompt = $prompt + "`n" + $Hint }
    $prompt = $prompt + "`nSource Text:`n" + $En
    $mt = 400
    if ($MaxTokens -lt $mt) { $mt = $MaxTokens }
    $body = @{
        model       = $Model
        messages    = @(@{ role = 'user'; content = $prompt })
        temperature = $Temp
        max_tokens  = $mt
        stream      = $false
    } | ConvertTo-Json -Depth 6 -Compress
    $bytes = [Text.Encoding]::UTF8.GetBytes($body)
    $lastErr = ''
    for ($attempt = 1; $attempt -le $MaxRetries; $attempt++) {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        try {
            $wc = New-Object System.Net.WebClient
            $wc.Encoding = [Text.Encoding]::UTF8
            $wc.Headers.Add('Content-Type', 'application/json; charset=utf-8')
            $raw = $wc.UploadData($Endpoint, 'POST', $bytes)
            $sw.Stop()
            $respText = [Text.Encoding]::UTF8.GetString($raw)
            $jr = $respText | ConvertFrom-Json
            $msg = $jr.choices[0].message
            $txt = [string]$msg.content
            $txt = $txt.Trim()
            if ($txt.Length -ge 2 -and $txt[0] -eq [char]34 -and $txt[$txt.Length - 1] -eq [char]34) {
                $txt = $txt.Substring(1, $txt.Length - 2).Trim()
            }
            $ct = 0
            $pt = 0
            if ($jr.usage) { $ct = [int]$jr.usage.completion_tokens; $pt = [int]$jr.usage.prompt_tokens }
            $script:httpReqs = $script:httpReqs + 1
            $script:lastSec = [Math]::Round($sw.Elapsed.TotalSeconds, 2)
            $script:lastFinish = [string]$jr.choices[0].finish_reason
            $script:lastModel = [string]$jr.model
            return $txt
        } catch {
            $sw.Stop()
            $lastErr = ([string]$_.Exception.Message)
            if ($lastErr.Length -gt 120) { $lastErr = $lastErr.Substring(0, 120) }
            if ($attempt -lt $MaxRetries) { Start-Sleep -Seconds ([Math]::Min($RetryDelaySec * $attempt, 20)) }
        }
    }
    $script:lastErr = $lastErr
    return $null
}

# --- google cloud translation request: one batch of unique plain lines, one target level ----------
# Returns a hashtable english -> thai text. Throws on failure (fatal HTTP 400/401/403 stops at once).
function Invoke-MtGoogle([string[]]$Texts) {
    $map = @{}
    if (-not $Texts -or $Texts.Count -eq 0) { return $map }
    $body = @{ q = @($Texts); source = 'en'; target = 'th'; format = 'text' } | ConvertTo-Json -Depth 5 -Compress
    $bytes = [Text.Encoding]::UTF8.GetBytes($body)
    $lastErr = ''
    for ($attempt = 1; $attempt -le $MaxRetries; $attempt++) {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        try {
            $resp = Invoke-WebRequest -Uri $script:googleUrl -Method Post -ContentType 'application/json; charset=utf-8' -Body $bytes -UseBasicParsing -TimeoutSec $TimeoutSec
            $sw.Stop()
            $jr = $resp.Content | ConvertFrom-Json
            $tr = @($jr.data.translations)
            if ($tr.Count -ne $Texts.Count) { throw ("unexpected translation count " + $tr.Count + "/" + $Texts.Count) }
            for ($i = 0; $i -lt $Texts.Count; $i++) {
                $tt = [string]$tr[$i].translatedText
                $tt = [System.Net.WebUtility]::HtmlDecode($tt).Trim()
                $map[$Texts[$i]] = $tt
            }
            $script:httpReqs = $script:httpReqs + 1
            $script:lastSec = [Math]::Round($sw.Elapsed.TotalSeconds, 2)
            $script:lastFinish = 'stop'
            $script:lastModel = 'google-nmt'
            return $map
        } catch {
            $sw.Stop()
            $msg = [string]$_.Exception.Message
            $code = 0
            $r = $_.Exception.Response
            if ($r) { try { $code = [int]$r.StatusCode } catch { $code = 0 } }
            if ($script:googleKey) {
                $msg = $msg.Replace($script:googleKey, '***')
                $msg = $msg.Replace([Uri]::EscapeDataString($script:googleKey), '***')
            }
            if ($msg.Length -gt 140) { $msg = $msg.Substring(0, 140) }
            if ($code -eq 400 -or $code -eq 401 -or $code -eq 403) {
                throw ("Google translation request rejected (HTTP " + $code + "): " + $msg + " - check the API key, Cloud Translation API enablement and billing")
            }
            $lastErr = $msg
            if ($attempt -lt $MaxRetries) { Start-Sleep -Seconds ([Math]::Min($RetryDelaySec * $attempt, 30)) }
        }
    }
    $script:lastErr = $lastErr
    throw ("Google translation request failed after retries: " + $lastErr)
}

# --- main loop ------------------------------------------------------------------------------------
$accepted = 0
$rejected = 0
$tmUsed = 0
$requests = 0
$badByReason = @{}
$script:lastSec = 0
$script:lastModel = ''
$script:lastFinish = ''
$script:httpReqs = 0
$swAll = [System.Diagnostics.Stopwatch]::StartNew()
$total = $pending.Count
$pos = 0
while ($pos -lt $total) {
    $batch = @($pending.GetRange($pos, [Math]::Min($BatchSize, $total - $pos)))
    $outSb = New-Object System.Text.StringBuilder
    $rejSb = New-Object System.Text.StringBuilder
    if ($Engine -eq 'typhoon') {
        # local engine: one request per level per line; identical lines in this batch share the result
        $cache = @{}
        foreach ($row in $batch) {
            $en = [string]$row.En
            $t = $null
            $why = ''
            if ($cache.ContainsKey($en)) { $t = $cache[$en] }
            for ($round = 1; $round -le $MaxRounds; $round++) {
                if ($null -ne $t) {
                    $why = Test-MtRow $en ([string]$t.L1) ([string]$t.L2) ([string]$t.L3)
                    if ($why -eq '') { break }
                }
                if ($why -eq 'spanish-line') { break }
                $t = @{ L1 = ''; L2 = ''; L3 = '' }
                $okAll = $true
                $hint = ''
                if ($round -gt 1) {
                    $hint = 'IMPORTANT: the previous answer was rejected (' + $why + '). Return only one Thai translation line. Keep every swear word at full force with real Thai profanity (never soften or drop it), no Latin letters, no notes.'
                }
                foreach ($lvl in $script:selLevels) {
                    $txt = Invoke-MtTyphoon $en $lvl $hint
                    if ($null -eq $txt) { $okAll = $false } else { $t[$lvl] = [string]$txt }
                }
                if (-not $okAll) { $why = 'no-response' } else { $why = Test-MtRow $en ([string]$t.L1) ([string]$t.L2) ([string]$t.L3) }
                if ($why -eq '' -or $why -eq 'spanish-line') { break }
            }
            $cache[$en] = $t
            if ($why -eq '' -and $null -ne $t) {
                [void]$outSb.Append($row.Table + "`t" + $row.Hash + "`t" + ([string]$t.L1).Trim() + "`t" + ([string]$t.L2).Trim() + "`t" + ([string]$t.L3).Trim() + "`n")
                $accepted++
            } else {
                if (-not $why) { $why = 'no-response' }
                $l1 = ''; $l2 = ''; $l3 = ''
                if ($null -ne $t) { $l1 = ([string]$t.L1).Trim(); $l2 = ([string]$t.L2).Trim(); $l3 = ([string]$t.L3).Trim() }
                [void]$rejSb.Append($row.Key + "`t" + $why + "`t" + $l1 + "`t" + $l2 + "`t" + $l3 + "`n")
                $rejected++
                if (-not $badByReason.ContainsKey($why)) { $badByReason[$why] = 0 }
                $badByReason[$why] = $badByReason[$why] + 1
            }
        }
        $requests = $script:httpReqs
    } elseif ($usesGoogle) {
        # google cloud translation: one request for all unique lines of the batch, then the checker.
        # hybrid: any line that fails the checker is retried with the local typhoon engine here.
        $uniq = New-Object System.Collections.ArrayList
        $uniqSeen = @{}
        $tmOk = @{}
        for ($k = 0; $k -lt $batch.Count; $k++) {
            $en = [string]$batch[$k].En
            if ($null -ne $script:tm) {
                if (-not $tmOk.ContainsKey($en)) {
                    $good = $false
                    if ($script:tm.ContainsKey($en)) {
                        $tv = [string]$script:tm[$en]
                        $good = ((Test-MtRow $en $tv '' '') -eq '')
                    }
                    $tmOk[$en] = $good
                }
                if ($tmOk[$en]) { continue }
            }
            if (-not $uniqSeen.ContainsKey($en)) { $uniqSeen[$en] = $true; [void]$uniq.Add($en) }
        }
        $gmap = @{}
        if ($uniq.Count -gt 0) {
            try { $gmap = Invoke-MtGoogle ([string[]]$uniq.ToArray()) } catch { Write-Output ("lp-mt: " + $_.Exception.Message); exit 1 }
        }
        $selLvl = $script:selLevels[0]
        $cache = @{}
        foreach ($row in $batch) {
            $en = [string]$row.En
            $t = @{ L1 = ''; L2 = ''; L3 = '' }
            $why = 'no-response'
            if ($tmOk.ContainsKey($en) -and $tmOk[$en]) {
                $t[$selLvl] = [string]$script:tm[$en]
                $why = ''
                $tmUsed++
            } elseif ($gmap.ContainsKey($en)) {
                $t[$selLvl] = [string]$gmap[$en]
                $why = Test-MtRow $en ([string]$t.L1) ([string]$t.L2) ([string]$t.L3)
            }
            if ($why -ne '' -and $Engine -eq 'hybrid' -and $why -ne 'spanish-line') {
                $h = $null
                if ($cache.ContainsKey($en)) { $h = $cache[$en] }
                for ($round = 1; $round -le $MaxRounds; $round++) {
                    if ($null -ne $h) {
                        $why = Test-MtRow $en ([string]$h.L1) ([string]$h.L2) ([string]$h.L3)
                        if ($why -eq '') { break }
                    }
                    if ($why -eq 'spanish-line') { break }
                    $h = @{ L1 = ''; L2 = ''; L3 = '' }
                    $okAll = $true
                    $hint = ''
                    if ($round -gt 1) {
                        $hint = 'IMPORTANT: the previous answer was rejected (' + $why + '). Return only one Thai translation line. Keep every swear word at full force with real Thai profanity (never soften or drop it), no Latin letters, no notes.'
                    }
                    foreach ($lvl in $script:selLevels) {
                        $txt = Invoke-MtTyphoon $en $lvl $hint
                        if ($null -eq $txt) { $okAll = $false } else { $h[$lvl] = [string]$txt }
                    }
                    if (-not $okAll) { $why = 'no-response' } else { $why = Test-MtRow $en ([string]$h.L1) ([string]$h.L2) ([string]$h.L3) }
                    if ($why -eq '' -or $why -eq 'spanish-line') { break }
                }
                $cache[$en] = $h
                if ($null -ne $h) { $t = $h }
            }
            if ($why -eq '' -and $null -ne $t) {
                [void]$outSb.Append($row.Table + "`t" + $row.Hash + "`t" + ([string]$t.L1).Trim() + "`t" + ([string]$t.L2).Trim() + "`t" + ([string]$t.L3).Trim() + "`n")
                $accepted++
            } else {
                if (-not $why) { $why = 'no-response' }
                [void]$rejSb.Append($row.Key + "`t" + $why + "`t" + ([string]$t.L1).Trim() + "`t" + ([string]$t.L2).Trim() + "`t" + ([string]$t.L3).Trim() + "`n")
                $rejected++
                if (-not $badByReason.ContainsKey($why)) { $badByReason[$why] = 0 }
                $badByReason[$why] = $badByReason[$why] + 1
            }
        }
        $requests = $script:httpReqs
    } else {
        # de-duplicate identical source lines inside the batch (same English -> one request slot)
        $uniq = New-Object System.Collections.ArrayList
        $uniqIx = @{}
        for ($k = 0; $k -lt $batch.Count; $k++) {
            $en = [string]$batch[$k].En
            if (-not $uniqIx.ContainsKey($en)) {
                [void]$uniq.Add([pscustomobject]@{ En = $en })
                $uniqIx[$en] = $uniq.Count
            }
        }
        $toSend = New-Object System.Collections.ArrayList
        foreach ($u in $uniq) { [void]$toSend.Add($u) }
        $got = $null
        for ($round = 1; $round -le $MaxRounds -and $toSend.Count -gt 0; $round++) {
            $rmap = $null
            try {
                $rmap = Invoke-MtRequest ($toSend.ToArray()) $round
                $requests++
                if ($null -eq $got) { $got = @{} }
                $next = New-Object System.Collections.ArrayList
                $slotNo = 0
                foreach ($u in $toSend) {
                    $slotNo++
                    if ($rmap.ContainsKey($slotNo)) { $got[$u.En] = $rmap[$slotNo] }
                    else { [void]$next.Add($u) }
                }
                $toSend = $next
            } catch {
                # after all retries this round's rows get no-response and stay untranslated
                $toSend = New-Object System.Collections.ArrayList
            }
            if ($toSend.Count -gt 0 -and $round -lt $MaxRounds) { Start-Sleep -Seconds 2 }
        }
        # evaluate each row of the batch
        for ($k = 0; $k -lt $batch.Count; $k++) {
            $row = $batch[$k]
            $en = [string]$row.En
            if ($got -and $got.ContainsKey($en)) {
                $t = $got[$en]
                $why = Test-MtRow $en ([string]$t.L1) ([string]$t.L2) ([string]$t.L3)
                if ($why -eq '') {
                    [void]$outSb.Append($row.Table + "`t" + $row.Hash + "`t" + ([string]$t.L1).Trim() + "`t" + ([string]$t.L2).Trim() + "`t" + ([string]$t.L3).Trim() + "`n")
                    $accepted++
                    continue
                }
                [void]$rejSb.Append($row.Key + "`t" + $why + "`t" + ([string]$t.L1).Trim() + "`t" + ([string]$t.L2).Trim() + "`t" + ([string]$t.L3).Trim() + "`n")
            } else {
                [void]$rejSb.Append($row.Key + "`t" + "no-response" + "`t`t`t`n")
                $why = 'no-response'
            }
            $rejected++
            if (-not $badByReason.ContainsKey($why)) { $badByReason[$why] = 0 }
            $badByReason[$why] = $badByReason[$why] + 1
        }
    }
    if ($outSb.Length -gt 0) { [IO.File]::AppendAllText($Out, $outSb.ToString(), $enc) }
    if ($rejSb.Length -gt 0) { [IO.File]::AppendAllText($rejectPath, $rejSb.ToString(), $enc) }
    $pos += $batch.Count
    $el = $swAll.Elapsed.TotalSeconds
    $rate = 0.0
    if ($el -gt 0) { $rate = [Math]::Round($accepted / $el, 2) }
    if ($pos -lt $total) {
        Write-Output ("progress {0}/{1} ok={2} bad={3} rate={4}/s last={5}s finish={6}" -f $pos, $total, $accepted, $rejected, $rate, $script:lastSec, $script:lastFinish)
    } else {
        Write-Output ("progress {0}/{1} ok={2} bad={3} rate={4}/s last={5}s finish={6}" -f $pos, $total, $accepted, $rejected, $rate, $script:lastSec, $script:lastFinish)
    }
    if ($PaceMs -gt 0 -and $pos -lt $total) { Start-Sleep -Milliseconds $PaceMs }
}
$el = [Math]::Round($swAll.Elapsed.TotalSeconds, 1)
$rateAll = 0.0
if ($el -gt 0) { $rateAll = [Math]::Round($accepted / $el, 2) }
Write-Output ("lp-mt: pending={0} accepted={1} rejected={2} requests={3} sec={4} rate={5}/s out={6}" -f $total, $accepted, $rejected, $requests, $el, $rateAll, $Out)
if ($tmUsed -gt 0) { Write-Output ("lp-mt: tm-reused=" + $tmUsed) }
if ($badByReason.Count -gt 0) {
    $summary = @()
    foreach ($rk in ($badByReason.Keys | Sort-Object)) { $summary += ($rk + '=' + $badByReason[$rk]) }
    Write-Output ("lp-mt: reject reasons: " + ($summary -join ' '))
}
exit 0
