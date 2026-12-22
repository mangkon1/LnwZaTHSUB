# lp-import-mod.ps1 - turn a built PO into a vicerpf mod folder and check it (optional: pack it)
# ASCII only. Needs vicerpf.exe (not bundled, see docs\pipeline.md) and the installed game's exe path.
# Nothing is written into the game folder by this script: it writes to -ModDir / -PackOut only.
# Example:
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\lp-import-mod.ps1 -GameDir "<game folder>" -Exe "<game folder>\<game exe>" `
#       -Vicerpf D:\tmp\rpf-tools\vicerpf\vicerpf-v0.9.8-windows-x64\vicerpf.exe `
#       -Po out\american_th_sub_l2.po -ModDir D:\tmp\lp-test\mod-l2 -PackOut D:\tmp\lp-test\pack-l2
param(
    [Parameter(Mandatory = $true)][string]$GameDir,
    [Parameter(Mandatory = $true)][string]$Exe,
    [Parameter(Mandatory = $true)][string]$Vicerpf,
    [Parameter(Mandatory = $true)][string]$Po,
    [Parameter(Mandatory = $true)][string]$ModDir,
    [string]$PackOut = ''
)
$ErrorActionPreference = 'Stop'
foreach ($f in @($GameDir, $Exe, $Vicerpf, $Po)) { if (-not (Test-Path -LiteralPath $f)) { throw ("not found: " + $f) } }

function Invoke-LpTool([string]$Label, [string[]]$ArgList) {
    Write-Output ("-- " + $Label)
    & $Vicerpf @ArgList
    $rc = $LASTEXITCODE
    if ($null -ne $rc -and $rc -ne 0) { throw ("{0} failed (exit {1})" -f $Label, $rc) }
}

Invoke-LpTool 'lang import' @('--exe', $Exe, 'lang', 'import', $GameDir, $Po, '-o', $ModDir)
Invoke-LpTool 'mod check' @('mod', 'check', $GameDir, $ModDir)
if ($PackOut) { Invoke-LpTool 'mod pack' @('mod', 'pack', $GameDir, $ModDir, '-o', $PackOut) }
Write-Output ("done: mod folder = {0}" -f $ModDir)
if ($PackOut) { Write-Output ("packed mod = {0}" -f $PackOut) }
