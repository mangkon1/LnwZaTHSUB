# lp-check-keys.ps1 - validate a translation TSV against a game PO file before building a pack
# ASCII only. Checks: every key exists in the PO, columns are filled (subtitle rows may be L1-only:
# L2 and L3 empty together, counted as pendingLevels), placeholders ({0}, ~x~, $x) match the msgid.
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
$missing = 0; $badCols = 0; $badTokens = 0; $identical = 0; $multi = 0; $pending = 0
foreach ($row in $rows) {
    $key = $row.Table + '/' + $row.Hash
    if (-not $poMap.ContainsKey($key)) { Write-Output ("MISSING key {0} (line {1})" -f $key, $row.LineNo); $missing++; continue }
    $entry = $poMap[$key]
    if ($entry.MsgstrLines -gt 1) { Write-Output ("MULTI-LINE msgstr {0} (line {1})" -f $key, $row.LineNo); $multi++ }
    $levels = if ($Kind -eq 'subtitle') { @(0, 1, 2) } else { @(0) }
    if ($Kind -eq 'subtitle') {
        if ($row.Cols.Length -lt 3 -or -not $row.Cols[0]) { Write-Output ("BAD columns on line {0} ({1}): need L1" -f $row.LineNo, $key); $badCols++; continue }
        $hasL2 = [bool]$row.Cols[1]
        $hasL3 = [bool]$row.Cols[2]
        if (-not $hasL2 -and -not $hasL3) {
            # L1-only row: L2 and L3 stay empty until they are translated in a later pass
            $pending++; $levels = @(0)
        } elseif (-not $hasL2 -or -not $hasL3) {
            Write-Output ("BAD columns on line {0} ({1}): L2 and L3 must be both filled or both empty" -f $row.LineNo, $key); $badCols++; continue
        } elseif ($row.Cols[0] -eq $row.Cols[1] -and $row.Cols[1] -eq $row.Cols[2]) { $identical++ }
    }
    $want = Get-LpTokens $entry.Msgid
    foreach ($ix in $levels) {
        $got = Get-LpTokens $row.Cols[$ix]
        if ($got -ne $want) { Write-Output ("PLACEHOLDER mismatch {0} col {1}: msgid has [{2}] text has [{3}]" -f $key, ($ix + 1), $want, $got); $badTokens++ }
    }
}
$bad = $missing + $badCols + $badTokens + $multi
Write-Output ("rows={0} missing={1} badCols={2} placeholderMismatch={3} multiLineMsgstr={4} identicalLevels={5} pendingLevels={6}" -f $rows.Count, $missing, $badCols, $badTokens, $multi, $identical, $pending)
if ($bad -gt 0) { Write-Output 'check-keys: FAILED'; exit 1 }
Write-Output 'check-keys: OK'
exit 0
