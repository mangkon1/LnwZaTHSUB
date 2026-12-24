# lp-build-po.ps1 - write a new PO file with the pack's Thai text in msgstr (msgctxt/msgid are left untouched)
# ASCII only. The input PO is never modified; only -OutPo is written.
# All TSVs use 3 columns: table<TAB>0xHASH<TAB>text (single Thai text column, L1 only; no levels).
# Examples:
#   -Overlay : rows of an overlay.tsv (table, hash, text)
#   -Source  : rows of a translation TSV (table, hash, text)
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-build-po.ps1 -BasePo american.po -Overlay packs\th-menu\overlay.tsv -OutPo out\american_th_menu.po
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-build-po.ps1 -BasePo american.po -Source translation\subtitles_th.tsv -OutPo out\american_th_sub.po
param(
    [Parameter(Mandatory = $true)][string]$BasePo,
    [string]$Overlay = '',
    [string]$Source = '',
    [Parameter(Mandatory = $true)][string]$OutPo
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lp-lib.ps1')

$editMap = New-Object 'System.Collections.Generic.Dictionary[string,string]'
if ($Overlay) {
    foreach ($row in @(Read-LpTsvRows $Overlay)) {
        $k = $row.Table + '/' + $row.Hash
        if ($editMap.ContainsKey($k)) { throw ("duplicate key in overlay: " + $k) }
        $editMap[$k] = $row.Cols[0]
    }
} elseif ($Source) {
    foreach ($row in @(Read-LpTsvRows $Source)) {
        $k = $row.Table + '/' + $row.Hash
        if ($row.Cols.Length -ne 1) { throw ("line {0}: source needs exactly 3 columns (table, hash, text)" -f $row.LineNo) }
        $text = $row.Cols[0]
        if (-not $text) { throw ("line {0}: empty text for {1}" -f $row.LineNo, $k) }
        if ($editMap.ContainsKey($k)) { throw ("duplicate key in source: " + $k) }
        $editMap[$k] = $text
    }
} else { throw 'give -Overlay <overlay.tsv> or -Source <translation.tsv>' }
if ($editMap.Count -eq 0) { throw 'no rows to patch' }

$lines = [IO.File]::ReadAllLines($BasePo, [Text.Encoding]::UTF8)
$done = New-Object 'System.Collections.Generic.HashSet[string]'
$curKey = $null
for ($i = 0; $i -lt $lines.Length; $i++) {
    $ln = $lines[$i]
    if ($ln.StartsWith('msgctxt "')) {
        $curKey = ConvertFrom-LpPoQuoted $ln
        continue
    }
    if ($ln.Length -eq 0) { $curKey = $null; continue }
    if ($ln.StartsWith('msgstr "') -and $null -ne $curKey -and $editMap.ContainsKey($curKey)) {
        if ($i + 1 -lt $lines.Length -and $lines[$i + 1].StartsWith('"')) {
            throw ("multi-line msgstr on a patched key (PO line " + ($i + 1) + "): " + $curKey)
        }
        $lines[$i] = 'msgstr "' + (ConvertTo-LpPoQuoted $editMap[$curKey]) + '"'
        [void]$done.Add($curKey)
    }
}
$missing = New-Object System.Collections.ArrayList
foreach ($k in $editMap.Keys) { if (-not $done.Contains($k)) { [void]$missing.Add($k) } }
if ($missing.Count -gt 0) {
    $missing.Sort()
    throw ("key(s) not found in PO ({0}): {1}" -f $missing.Count, (($missing | Select-Object -First 8) -join ', '))
}
$outDir = Split-Path -Parent $OutPo
if ($outDir -and -not (Test-Path -LiteralPath $outDir)) { [void](New-Item -ItemType Directory -Path $outDir -Force) }
[IO.File]::WriteAllLines($OutPo, $lines, (New-Object System.Text.UTF8Encoding($false)))
Write-Output ("patched {0} entr(y/ies) -> {1}" -f $done.Count, $OutPo)
