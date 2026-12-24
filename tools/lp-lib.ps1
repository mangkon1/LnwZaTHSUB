# lp-lib.ps1 - shared helpers for the LnwZaTHSUB language pack tools (Windows PowerShell 5.1).
# ASCII only, no BOM. Dot-source from another tool:  . (Join-Path $PSScriptRoot 'lp-lib.ps1')
# Overlay rows are:  <table64>.zldbmt <TAB> 0xHASH <TAB> text   (no header; '#' comments allowed)

$script:LpHashRx  = '^0x[0-9A-F]{8}$'
$script:LpTableRx = '^[0-9a-f]{16}\.zldbmt$'
$script:LpIdRx    = '^[a-z0-9][a-z0-9-]{1,31}$'

function Get-LpSha256([string]$Path) {
    $sha = [Security.Cryptography.SHA256]::Create()
    $fs = [IO.File]::OpenRead($Path)
    try { $hashBytes = $sha.ComputeHash($fs) } finally { $fs.Dispose(); $sha.Dispose() }
    return (($hashBytes | ForEach-Object { $_.ToString('x2') }) -join '')
}

function ConvertTo-LpNormHash([string]$Text) {
    $t = $Text.Trim()
    if ($t.StartsWith('0x') -or $t.StartsWith('0X')) { $t = $t.Substring(2) }
    return ('0x' + $t.ToUpperInvariant())
}

function ConvertFrom-LpNormHash([string]$Text) {
    $t = $Text.Trim()
    if ($t -notmatch $script:LpHashRx) { throw ("bad hash: " + $Text) }
    return $t
}

# Reads a translation or overlay TSV. Returns rows: Table, Hash, Cols (text columns after the hash), LineNo.
function Read-LpTsvRows([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { throw ("TSV not found: " + $Path) }
    $rows = New-Object System.Collections.ArrayList
    $lineNo = 0
    foreach ($raw in [IO.File]::ReadAllLines($Path, [Text.Encoding]::UTF8)) {
        $lineNo++
        $line = $raw.TrimEnd("`r")
        if ($line.Length -eq 0 -or $line.StartsWith('#')) { continue }
        $parts = $line.Split("`t")
        if ($parts.Length -lt 3) { throw ("{0}:{1}: expected at least 3 tab-separated columns" -f $Path, $lineNo) }
        if ($parts[0].Trim() -eq 'table' -and $parts[1].Trim() -eq 'hash') { continue }
        $tbl = $parts[0].Trim()
        if ($tbl -notmatch $script:LpTableRx) { throw ("{0}:{1}: bad table name '{2}'" -f $Path, $lineNo, $tbl) }
        $hx = ConvertTo-LpNormHash $parts[1]
        if ($hx -notmatch $script:LpHashRx) { throw ("{0}:{1}: bad hash '{2}'" -f $Path, $lineNo, $parts[1]) }
        $cols = New-Object System.Collections.ArrayList
        for ($k = 2; $k -lt $parts.Length; $k++) { [void]$cols.Add($parts[$k].Trim()) }
        [void]$rows.Add([pscustomobject]@{ Table = $tbl; Hash = $hx; Cols = [string[]]$cols.ToArray(); LineNo = $lineNo })
    }
    return $rows
}

# Decodes the text inside the double quotes of one PO line ("msgid \"...\"" or "\"...\"").
function ConvertFrom-LpPoQuoted([string]$Line) {
    $a = $Line.IndexOf('"'); $b = $Line.LastIndexOf('"')
    if ($a -lt 0 -or $b -le $a) { return '' }
    $body = $Line.Substring($a + 1, $b - $a - 1)
    $sb = New-Object System.Text.StringBuilder
    for ($i = 0; $i -lt $body.Length; $i++) {
        $ch = $body[$i]
        if ($ch -eq '\' -and ($i + 1) -lt $body.Length) {
            $i++; $nx = $body[$i]
            switch ($nx) {
                'n' { [void]$sb.Append("`n") }
                'r' { [void]$sb.Append("`r") }
                't' { [void]$sb.Append("`t") }
                '"' { [void]$sb.Append('"') }
                '\' { [void]$sb.Append('\') }
                default { [void]$sb.Append('\'); [void]$sb.Append($nx) }
            }
        } else { [void]$sb.Append($ch) }
    }
    return $sb.ToString()
}

# Escapes a text for a single-line msgstr "..." value.
function ConvertTo-LpPoQuoted([string]$Text) {
    $sb = New-Object System.Text.StringBuilder
    foreach ($ch in $Text.ToCharArray()) {
        switch ($ch) {
            '"' { [void]$sb.Append('\"') }
            '\' { [void]$sb.Append('\\') }
            "`n" { [void]$sb.Append('\n') }
            "`r" { [void]$sb.Append('\r') }
            "`t" { [void]$sb.Append('\t') }
            default { [void]$sb.Append($ch) }
        }
    }
    return $sb.ToString()
}

# Scans a vicerpf PO file: returns a hashtable msgctxt -> @{ Msgid = <decoded msgid>; MsgstrLines = <quoted lines of msgstr> }.
function Read-LpPo([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { throw ("PO not found: " + $Path) }
    $map = @{}
    $key = $null; $state = ''; $buf = $null; $strLines = 0
    foreach ($raw in [IO.File]::ReadAllLines($Path, [Text.Encoding]::UTF8)) {
        $ln = $raw.TrimEnd("`r")
        if ($ln.StartsWith('msgctxt "')) {
            $key = ConvertFrom-LpPoQuoted $ln; $state = ''; continue
        }
        if ($ln.StartsWith('msgid "')) {
            if ($null -ne $key) { $buf = ConvertFrom-LpPoQuoted $ln }
            $state = 'msgid'; continue
        }
        if ($ln.StartsWith('msgstr "')) {
            if ($null -ne $key -and $state -eq 'msgid') { $map[$key] = @{ Msgid = $buf; MsgstrLines = 1 }; $state = 'msgstr' }
            continue
        }
        if ($ln.StartsWith('"')) {
            if ($null -ne $key -and $state -eq 'msgid') { $buf += (ConvertFrom-LpPoQuoted $ln) }
            elseif ($null -ne $key -and $state -eq 'msgstr' -and $map.ContainsKey($key)) { $map[$key].MsgstrLines++ }
            continue
        }
        if ($ln.Length -eq 0) { $key = $null; $state = ''; $buf = $null }
    }
    return $map
}

function Write-LpUtf8([string]$Path, [string[]]$Lines) {
    [IO.File]::WriteAllLines($Path, $Lines, (New-Object System.Text.UTF8Encoding($false)))
}

function Read-LpJson([string]$Path) {
    return ([IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8) | ConvertFrom-Json)
}

# Rebuilds packs\index.json from the pack.json files under packs\.
function Update-LpIndex([string]$PacksDir) {
    $entries = New-Object System.Collections.ArrayList
    foreach ($dir in @(Get-ChildItem -LiteralPath $PacksDir -Directory | Sort-Object Name)) {
        $manifest = Join-Path $dir.FullName 'pack.json'
        if (-not (Test-Path -LiteralPath $manifest)) { continue }
        $meta = Read-LpJson $manifest
        $files = New-Object System.Collections.ArrayList
        if ([string]$meta.kind -eq 'mod') {
            foreach ($mf in @($meta.files)) {
                $leaf = [string]$mf.path
                if ($leaf -notmatch '^[A-Za-z0-9._-]{1,64}$') { throw ("bad mod file leaf in " + $manifest + ": " + $leaf) }
                $fp = Join-Path $dir.FullName $leaf
                if (-not (Test-Path -LiteralPath $fp -PathType Leaf)) { throw ("mod file missing: " + $fp) }
                [void]$files.Add([ordered]@{
                    path   = ('packs/' + $meta.id + '/' + $leaf)
                    size   = [int64](Get-Item -LiteralPath $fp).Length
                    sha256 = (Get-LpSha256 $fp)
                })
            }
            if ($files.Count -eq 0) { throw ("mod pack lists no files: " + $manifest) }
        } else {
            $overlayPath = Join-Path $dir.FullName ([string]$meta.overlay.path)
            [void]$files.Add([ordered]@{
                path   = ('packs/' + $meta.id + '/' + [string]$meta.overlay.path)
                size   = [int64](Get-Item -LiteralPath $overlayPath).Length
                sha256 = (Get-LpSha256 $overlayPath)
            })
        }
        [void]$entries.Add([ordered]@{
            id             = [string]$meta.id
            kind           = [string]$meta.kind
            lang           = [string]$meta.lang
            level          = [int]$meta.level
            name           = [string]$meta.name
            version        = [string]$meta.version
            entries        = [int]$meta.entries
            path           = ('packs/' + $meta.id)
            manifestSize   = [int64](Get-Item -LiteralPath $manifest).Length
            manifestSha256 = (Get-LpSha256 $manifest)
            files          = [object[]]$files.ToArray()
        })
    }
    $index = [ordered]@{
        schema   = 1
        repo     = 'mangkon1/LnwZaTHSUB'
        branch   = 'main'
        baseUrl  = 'https://raw.githubusercontent.com/mangkon1/LnwZaTHSUB/main'
        packs    = [object[]]$entries.ToArray()
    }
    $json = ($index | ConvertTo-Json -Depth 8)
    $out = Join-Path $PacksDir 'index.json'
    Write-LpUtf8 $out @($json)
    return ($entries.Count)
}
