# lp-worklist.ps1 - list untranslated keys of exported English table JSON files (local scratch only)
# ASCII only. The output contains original game text: write it to a scratch folder (e.g. D:\tmp\...),
# never inside this repository.
# Example (from the repo root, Windows PowerShell 5.1):
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-worklist.ps1 `
#       -JsonDir D:\tmp\subs-export\json_en\...\8410e9bb60b98d7e.rpf `
#       -Tsv translation\subtitles_th.tsv -Table 000321b17c6ea590.zldbmt -Max 60 -Out D:\tmp\worklist.tsv
# Output columns: table<TAB>hash<TAB>english   (sorted by table, then hash)
param(
    [Parameter(Mandatory = $true)][string]$JsonDir,
    [string]$Tsv = '',
    [string]$Table = '',
    [ValidateSet('menu', 'subtitle')][string]$Kind = 'subtitle',
    [int]$Max = 0,
    [Parameter(Mandatory = $true)][string]$Out
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lp-lib.ps1')
if (-not (Test-Path -LiteralPath $JsonDir)) { throw ("JsonDir not found: " + $JsonDir) }

$done = New-Object 'System.Collections.Generic.HashSet[string]'
if ($Tsv) {
    foreach ($row in @(Read-LpTsvRows $Tsv)) {
        [void]$done.Add($row.Table + '/' + $row.Hash)
    }
}
$hexRx = '^0[xX][0-9A-Fa-f]{8}$'
$files = @(Get-ChildItem -LiteralPath $JsonDir -File -Filter '*.zldbmt.json' | Sort-Object Name)
if ($Table) { $files = @($files | Where-Object { $_.Name -eq ($Table + '.json') }) }
if ($files.Count -eq 0) { throw 'no table JSON files found' }

$outList = New-Object System.Collections.ArrayList
$named = 0
$reached = $false
foreach ($f in $files) {
    $tbl = $f.Name.Substring(0, $f.Name.Length - 5)
    $obj = [IO.File]::ReadAllText($f.FullName, [Text.Encoding]::UTF8) | ConvertFrom-Json
    $keys = New-Object 'System.Collections.Generic.List[string]'
    foreach ($p in $obj.PSObject.Properties) { $keys.Add($p.Name) }
    $keys.Sort([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($k in $keys) {
        if ($k -notmatch $hexRx) { $named++; continue }
        $h = '0x' + $k.Substring(2).ToUpperInvariant()
        if ($done.Contains($tbl + '/' + $h)) { continue }
        $v = [string]$obj.$k
        $v = ($v -replace "[`t`r`n]+", ' ').Trim()
        if (-not $v) { continue }
        [void]$outList.Add($tbl + "`t" + $h + "`t" + $v)
        if ($Max -gt 0 -and $outList.Count -ge $Max) { $reached = $true; break }
    }
    if ($reached) { break }
}
Write-LpUtf8 $Out ([string[]]$outList.ToArray())
Write-Output ("kind={0} tables={1} rows={2} skipped_named={3} -> {4}" -f $Kind, $files.Count, $outList.Count, $named, $Out)
