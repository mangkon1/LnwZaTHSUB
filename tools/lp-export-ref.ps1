# lp-export-ref.ps1 - local reference sheet for translators: key + original English text + current Thai text
# ASCII only. The output contains the game's original text: keep it on your PC and out of git (see .gitignore).
# Example: powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-export-ref.ps1 -Po american.po -Tsv translation\subtitles_th.tsv -Out ref\subtitles_th.ref.tsv
param(
    [Parameter(Mandatory = $true)][string]$Po,
    [Parameter(Mandatory = $true)][string]$Tsv,
    [Parameter(Mandatory = $true)][string]$Out
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lp-lib.ps1')

Write-Output ("reading PO: {0}" -f (Split-Path -Leaf $Po))
$poMap = Read-LpPo $Po
$rows = @(Read-LpTsvRows $Tsv)
$lines = New-Object System.Collections.ArrayList
$missing = 0
foreach ($row in $rows) {
    $key = $row.Table + '/' + $row.Hash
    $en = ''
    if ($poMap.ContainsKey($key)) { $en = ($poMap[$key].Msgid -replace "`r?`n", ' / ') } else { $missing++; $en = '<not in PO>' }
    $cols = @($en); foreach ($c in $row.Cols) { $cols += ($c -replace "`r?`n", ' / ') }
    [void]$lines.Add(($row.Table + "`t" + $row.Hash + "`t" + ($cols -join "`t")))
}
$outDir = Split-Path -Parent $Out
if ($outDir -and -not (Test-Path -LiteralPath $outDir)) { [void](New-Item -ItemType Directory -Path $outDir -Force) }
Write-LpUtf8 $Out ([string[]]$lines.ToArray())
Write-Output ("ref rows={0} missingInPo={1} -> {2}" -f $rows.Count, $missing, $Out)
Write-Output 'NOTE: reference files hold original game text. Do not commit them.'
