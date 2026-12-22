# lp-check-story.ps1 - QA check for the story-dialogue translation TSV (local JSON export used as reference).
# ASCII only, PowerShell 5.1, no BOM. Wide markup-token regex: ~[^~\s]{1,40}~  plus  {...}  and  $name
# (covers ~t~, ~n~, ~m~, ~tone~, ~sl:0:0.7~, ~BLIP_EMOJI_*~, ~COLOR_*~, ~INPUT_*~ and similar control tokens).
# Usage (from the repo root):
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-check-story.ps1 `
#       -JsonDir D:\tmp\...\story_json -Tsv translation\story_th.tsv
# The JSON folder and the worklist are local scratch only (they hold original game text); never commit them.
# Exit code 0 = OK, 1 = FAILED.
param(
    [Parameter(Mandatory = $true)][string]$JsonDir,
    [Parameter(Mandatory = $true)][string]$Tsv,
    [int]$MaxProblems = 30
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lp-lib.ps1')
if (-not (Test-Path -LiteralPath $JsonDir)) { throw ("JsonDir not found: " + $JsonDir) }
if (-not (Test-Path -LiteralPath $Tsv)) { throw ("TSV not found: " + $Tsv) }

$hexRx = '^0[xX][0-9A-Fa-f]{8}$'
$tokRx = '~[^~\s]{1,40}~|\{[^{}\r\n]*\}|\$\w+'
$thaiRx = '[\u0E01-\u0E5B]'
$badScriptRx = '[\u3000-\u9FFF\uAC00-\uD7AF\u1100-\u11FF\u3130-\u318F]'

# Returns the sorted markup tokens of a text joined by '|' (multiset signature) or '' when there are none.
function Get-LpTokenSignature([string]$Text) {
    $list = New-Object System.Collections.ArrayList
    foreach ($m in [regex]::Matches($Text, $tokRx)) { [void]$list.Add($m.Value) }
    if ($list.Count -eq 0) { return '' }
    $arr = $list.ToArray()
    [Array]::Sort($arr, [System.StringComparer]::Ordinal)
    return ($arr -join '|')
}

$tables = @{}
$namedKeys = 0
$problems = 0
function Add-LpStoryProblem([string]$Msg) {
    $script:problems++
    if ($script:problems -le $MaxProblems) { Write-Output ("PROBLEM " + $Msg) }
}

$rows = 0
$dup = 0
$seen = @{}
$tableCount = @{}
foreach ($row in @(Read-LpTsvRows $Tsv)) {
    $rows++
    $tbl = $row.Table
    $hx = $row.Hash
    $key = $tbl + '/' + $hx
    if ($seen.ContainsKey($key)) { $dup++; Add-LpStoryProblem ("duplicate key " + $key); continue }
    $seen[$key] = $true
    if ($row.Cols.Length -ne 3) {
        Add-LpStoryProblem ("expected 3 text columns (L1 L2 L3), got " + $row.Cols.Length + " " + $key)
        continue
    }
    if (-not $tables.ContainsKey($tbl)) {
        $jsonPath = Join-Path $JsonDir ($tbl + '.json')
        if (-not (Test-Path -LiteralPath $jsonPath)) {
            Add-LpStoryProblem ("table JSON not found: " + $tbl)
            $tables[$tbl] = $null
            continue
        }
        $obj = Read-LpJson $jsonPath
        $map = @{}
        foreach ($p in $obj.PSObject.Properties) {
            if ($p.Name -match $hexRx) { $map[(ConvertTo-LpNormHash $p.Name)] = [string]$p.Value }
            else { $namedKeys++ }
        }
        $tables[$tbl] = $map
    }
    $map = $tables[$tbl]
    if ($null -eq $map) { continue }
    if (-not $map.ContainsKey($hx)) { Add-LpStoryProblem ("key not in JSON " + $key); continue }
    $en = [string]$map[$hx]
    $enSig = Get-LpTokenSignature $en
    for ($lv = 0; $lv -lt 3; $lv++) {
        $txt = [string]$row.Cols[$lv]
        $col = 'L' + ($lv + 1)
        if ($txt.Length -eq 0) { Add-LpStoryProblem ($col + " empty " + $key); continue }
        if ($txt -notmatch $thaiRx) { Add-LpStoryProblem ($col + " missing Thai text " + $key) }
        if ($txt -match $badScriptRx) { Add-LpStoryProblem ($col + " CJK/Hangul characters " + $key) }
        if ($enSig -cne (Get-LpTokenSignature $txt)) { Add-LpStoryProblem ($col + " placeholder mismatch " + $key) }
        $tildes = $txt.Split('~').Length - 1
        if (($tildes % 2) -ne 0) { Add-LpStoryProblem ($col + " odd tilde count " + $key) }
    }
    if (-not $tableCount.ContainsKey($tbl)) { $tableCount[$tbl] = 0 }
    $tableCount[$tbl]++
}
Write-Output ("rows={0} tables={1} dup={2} skippedNamed={3} problems={4}" -f $rows, $tableCount.Count, $dup, $namedKeys, $problems)
if ($problems -gt 0) { Write-Output "check-story: FAILED"; exit 1 }
Write-Output "check-story: OK"
