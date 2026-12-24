# lp-make-pack.ps1 - build one language pack (packs\<id>\overlay.tsv + pack.json) and refresh packs\index.json
# ASCII only. Only the single Thai translation column is supported (L1 only, no L2/L3 levels):
# source rows are  table<TAB>0xHASH<TAB>text  (3 columns).
# Examples (from the repo root, Windows PowerShell 5.1):
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-make-pack.ps1 -Kind menu -Id th-menu `
#       -Name "Thai menu / UI" -Source translation\menu_ui.tsv -Version 0.4.0 -TotalStrings 36888
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-make-pack.ps1 -Kind subtitle -Id th-sub-l1 `
#       -Name "Thai subtitles" -Source translation\subtitles_th.tsv -Version 0.12.0 -TotalStrings 323915
param(
    [Parameter(Mandatory = $true)][ValidateSet('menu', 'subtitle')][string]$Kind,
    [Parameter(Mandatory = $true)][string]$Id,
    [int]$Level = -1,
    [Parameter(Mandatory = $true)][string]$Name,
    [string]$Version = '0.1.0',
    [Parameter(Mandatory = $true)][string]$Source,
    [string]$RepoRoot = '',
    [int]$TotalStrings = 0,
    [string]$Notes = ''
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lp-lib.ps1')
if (-not $RepoRoot) { $RepoRoot = Split-Path -Parent $PSScriptRoot }

if ($Id -notmatch $script:LpIdRx) { throw ("bad pack id '{0}' (lowercase letters, digits, dashes)" -f $Id) }
$expectedLevel = if ($Kind -eq 'menu') { 0 } else { 1 }
if ($Level -eq -1) { $Level = $expectedLevel }
if ($Level -ne $expectedLevel) {
    if ($Kind -eq 'menu') { throw 'menu packs use level 0' }
    throw 'subtitle packs use level 1 only (L1 only; L2/L3 were removed)'
}
if ($Version -notmatch '^\d+\.\d+\.\d+$') { throw ("bad version '{0}' (use x.y.z)" -f $Version) }

$rows = @(Read-LpTsvRows $Source)
if ($rows.Count -eq 0) { throw ("no rows in " + $Source) }
if ($rows[0].Cols.Length -ne 1) { throw 'translation TSV needs exactly 3 columns: table, hash, text (L1 only)' }

$seen = New-Object 'System.Collections.Generic.HashSet[string]'
$outLines = New-Object System.Collections.ArrayList
$sorted = $rows | Sort-Object Table, Hash
foreach ($row in $sorted) {
    $key = $row.Table + '/' + $row.Hash
    if (-not $seen.Add($key)) { throw ("duplicate key in {0}: {1} (line {2})" -f $Source, $key, $row.LineNo) }
    if ($row.Cols.Length -ne 1) { throw ("line {0}: row needs exactly 3 columns (table, hash, text)" -f $row.LineNo) }
    $text = $row.Cols[0]
    if (-not $text) { throw ("line {0}: text is empty for {1}" -f $row.LineNo, $key) }
    if ($text.Contains("`t")) { throw ("line {0}: text contains a tab" -f $row.LineNo) }
    if ($text -match "[`r`n]") { throw ("line {0}: text contains a line break" -f $row.LineNo) }
    [void]$outLines.Add(($row.Table + "`t" + $row.Hash + "`t" + $text))
}

$packDir = Join-Path (Join-Path $RepoRoot 'packs') $Id
[void](New-Item -ItemType Directory -Path $packDir -Force)
$overlayName = 'overlay.tsv'
$overlayPath = Join-Path $packDir $overlayName
Write-LpUtf8 $overlayPath ([string[]]$outLines.ToArray())
$overlaySize = [int64](Get-Item -LiteralPath $overlayPath).Length
$overlaySha = Get-LpSha256 $overlayPath

$percent = 0.0
if ($TotalStrings -gt 0) { $percent = [Math]::Round(100.0 * $outLines.Count / $TotalStrings, 4) }

$meta = [ordered]@{
    schema                = 1
    id                    = $Id
    kind                  = $Kind
    lang                  = 'th'
    level                 = $Level
    name                  = $Name
    version               = $Version
    gameBuild             = 'any'
    format                = 'overlay-tsv-v1'
    containsOriginalText  = $false
    entries               = $outLines.Count
    overlay               = [ordered]@{ path = $overlayName; size = $overlaySize; sha256 = $overlaySha; rows = $outLines.Count }
    coverage              = [ordered]@{ translated = $outLines.Count; total = $TotalStrings; percent = $percent }
    notes                 = $Notes
}
$manifestPath = Join-Path $packDir 'pack.json'
Write-LpUtf8 $manifestPath @(($meta | ConvertTo-Json -Depth 6))
$count = Update-LpIndex (Join-Path $RepoRoot 'packs')
Write-Output ("pack {0} v{1}: rows={2} overlay={3} bytes sha256={4}" -f $Id, $Version, $outLines.Count, $overlaySize, $overlaySha)
if ($TotalStrings -gt 0) { Write-Output ("coverage: {0}/{1} = {2}% of strings in the source table set" -f $outLines.Count, $TotalStrings, $percent) }
Write-Output ("packs/index.json updated ({0} pack(s))" -f $count)
