# lp-check-keys.ps1 - validate a translation TSV against a game PO file before building a pack
# ASCII only. Rows are 3 columns: table<TAB>0xHASH<TAB>text (single Thai text column, L1 only).
# Checks: every key exists in the PO, the text column is filled, placeholders ({0}, ~x~, $x) match the msgid.
# Example: powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-check-keys.ps1 -Po american.po -Tsv translation\menu_ui.tsv -Kind menu
# Exit code 0 = good, 1 = problems found.
param(
    [Parameter(Mandatory = $true)][string]$Po,
    [Parameter(Mandatory = $true)][string]$Tsv,
    [ValidateSet('menu', 'subtitle')][string]$Kind = 'menu'
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lp-lib.ps1')

function Get-LpTokens([string]$Text) {
    $list = New-Object System.Collections.ArrayList
    foreach ($m in [regex]::Matches($Text, '\{[^{}\r\n]*\}|~[A-Za-z0-9_]+~|\$\w+')) { [void]$list.Add($m.Value) }
    $arr = $list.ToArray(); [Array]::Sort($arr, [StringComparer]::Ordinal)
    return ($arr -join '|')
}

Write-Output ("reading PO: {0}" -f (Split-Path -Leaf $Po))
$poMap = Read-LpPo $Po
Write-Output ("PO entries: {0}" -f $poMap.Count)

$rows = @(Read-LpTsvRows $Tsv)
$missing = 0; $badCols = 0; $badTokens = 0; $multi = 0
foreach ($row in $rows) {
    $key = $row.Table + '/' + $row.Hash
    if (-not $poMap.ContainsKey($key)) { Write-Output ("MISSING key {0} (line {1})" -f $key, $row.LineNo); $missing++; continue }
    $entry = $poMap[$key]
    if ($entry.MsgstrLines -gt 1) { Write-Output ("MULTI-LINE msgstr {0} (line {1})" -f $key, $row.LineNo); $multi++ }
    if ($row.Cols.Length -ne 1 -or -not $row.Cols[0]) { Write-Output ("BAD columns on line {0} ({1}): need 3 columns table/hash/text" -f $row.LineNo, $key); $badCols++; continue }
    $want = Get-LpTokens $entry.Msgid
    $got = Get-LpTokens $row.Cols[0]
    if ($got -ne $want) { Write-Output ("PLACEHOLDER mismatch {0}: msgid has [{1}] text has [{2}]" -f $key, $want, $got); $badTokens++ }
}
$bad = $missing + $badCols + $badTokens + $multi
Write-Output ("rows={0} missing={1} badCols={2} placeholderMismatch={3} multiLineMsgstr={4}" -f $rows.Count, $missing, $badCols, $badTokens, $multi)
if ($bad -gt 0) { Write-Output 'check-keys: FAILED'; exit 1 }
Write-Output 'check-keys: OK'
exit 0
