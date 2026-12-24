# lp-verify.ps1 - check packs\index.json, every pack.json and every overlay file (sizes, SHA-256, row counts)
# ASCII only. Exit code 0 = all good, 1 = at least one problem.
param(
    [string]$RepoRoot = '',
    [switch]$Quiet
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lp-lib.ps1')
if (-not $RepoRoot) { $RepoRoot = Split-Path -Parent $PSScriptRoot }

$packsDir = Join-Path $RepoRoot 'packs'
$indexPath = Join-Path $packsDir 'index.json'
$errors = New-Object System.Collections.ArrayList
function Add-LpErr([string]$m) { [void]$errors.Add($m); if (-not $Quiet) { Write-Output ("FAIL " + $m) } }

if (-not (Test-Path -LiteralPath $indexPath)) { Add-LpErr 'packs/index.json is missing'; Write-Output 'verify: FAILED (no index)'; exit 1 }
$index = Read-LpJson $indexPath
if ([int]$index.schema -ne 1) { Add-LpErr ("index schema is {0}, expected 1" -f $index.schema) }
$indexIds = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($entry in @($index.packs)) {
    $id = [string]$entry.id
    [void]$indexIds.Add($id)
    $dir = Join-Path $packsDir $id
    $manifest = Join-Path $dir 'pack.json'
    if (-not (Test-Path -LiteralPath $manifest)) { Add-LpErr ("{0}: pack.json missing" -f $id); continue }
    $msha = Get-LpSha256 $manifest
    $msize = [int64](Get-Item -LiteralPath $manifest).Length
    if ($msha -ne [string]$entry.manifestSha256) { Add-LpErr ("{0}: pack.json sha256 differs from index" -f $id) }
    if ($msize -ne [int64]$entry.manifestSize) { Add-LpErr ("{0}: pack.json size differs from index" -f $id) }
    $meta = Read-LpJson $manifest
    if ([string]$meta.id -ne $id) { Add-LpErr ("{0}: pack.json id is '{1}'" -f $id, $meta.id) }
    if ([string]$meta.kind -ne [string]$entry.kind -or [int]$meta.level -ne [int]$entry.level) { Add-LpErr ("{0}: kind/level differs from index" -f $id) }
    if ([string]$meta.kind -eq 'mod') {
        if ([bool]$meta.containsOriginalText) { Add-LpErr ("{0}: containsOriginalText must stay false" -f $id) }
        $mfiles = @($meta.files)
        if ($mfiles.Count -eq 0) { Add-LpErr ("{0}: mod pack lists no files" -f $id) }
        foreach ($mf in $mfiles) {
            $leaf = [string]$mf.path
            if ($leaf -notmatch '^[A-Za-z0-9._-]{1,64}$') { Add-LpErr ("{0}: bad mod file leaf '{1}'" -f $id, $leaf); continue }
            $mfPath = Join-Path $dir $leaf
            if (-not (Test-Path -LiteralPath $mfPath -PathType Leaf)) { Add-LpErr ("{0}: mod file missing: {1}" -f $id, $leaf); continue }
            $mfSize = [int64](Get-Item -LiteralPath $mfPath).Length
            $mfSha = Get-LpSha256 $mfPath
            if ($mfSize -ne [int64]$mf.size -or $mfSha -ne ([string]$mf.sha256).ToLowerInvariant()) { Add-LpErr ("{0}: mod file differs from manifest: {1}" -f $id, $leaf) }
            $ifile = @($entry.files | Where-Object { [string]$_.path -eq ('packs/' + $id + '/' + $leaf) })
            if ($ifile.Count -ne 1) { Add-LpErr ("{0}: index has no file entry for {1}" -f $id, $leaf) }
            else {
                if ([string]$ifile[0].sha256 -ne $mfSha) { Add-LpErr ("{0}: {1} sha256 differs from index" -f $id, $leaf) }
                if ([int64]$ifile[0].size -ne $mfSize) { Add-LpErr ("{0}: {1} size differs from index" -f $id, $leaf) }
            }
        }
        if (-not $Quiet) {
            Write-Output ("OK   {0,-10} v{1} kind=mod level={2} files={3} entries={4}" -f $id, $meta.version, $meta.level, $mfiles.Count, $meta.entries)
        }
        continue
    }
    $overlayFile = Join-Path $dir ([string]$meta.overlay.path)
    if (-not (Test-Path -LiteralPath $overlayFile)) { Add-LpErr ("{0}: overlay file missing" -f $id); continue }
    $osha = Get-LpSha256 $overlayFile
    $osize = [int64](Get-Item -LiteralPath $overlayFile).Length
    if ($osha -ne [string]$meta.overlay.sha256) { Add-LpErr ("{0}: overlay sha256 differs from pack.json" -f $id) }
    if ($osize -ne [int64]$meta.overlay.size) { Add-LpErr ("{0}: overlay size differs from pack.json" -f $id) }
    $ifile = @($entry.files | Where-Object { [string]$_.path -eq ('packs/' + $id + '/' + [string]$meta.overlay.path) })
    if ($ifile.Count -ne 1) { Add-LpErr ("{0}: index has no file entry for the overlay" -f $id) }
    else {
        if ([string]$ifile[0].sha256 -ne $osha) { Add-LpErr ("{0}: overlay sha256 differs from index" -f $id) }
        if ([int64]$ifile[0].size -ne $osize) { Add-LpErr ("{0}: overlay size differs from index" -f $id) }
    }
    $rows = @()
    try { $rows = @(Read-LpTsvRows $overlayFile) } catch { Add-LpErr ("{0}: overlay does not parse: {1}" -f $id, $_.Exception.Message) }
    if ($rows.Count -ne [int]$meta.entries) { Add-LpErr ("{0}: overlay rows {1} != entries {2}" -f $id, $rows.Count, $meta.entries) }
    if ([bool]$meta.containsOriginalText) { Add-LpErr ("{0}: containsOriginalText must stay false" -f $id) }
    if ($meta.kind -eq 'subtitle' -and $meta.lang -eq 'th') {
        # Thai text must not be the English original: require at least one Thai character per row
        foreach ($r in $rows) {
            if ($r.Cols[0] -notmatch '[\u0E01-\u0E5B]') { Add-LpErr ("{0}: non-Thai text on {1}/{2}" -f $id, $r.Table, $r.Hash); break }
        }
    }
    if (-not $Quiet) {
        Write-Output ("OK   {0,-10} v{1} kind={2} level={3} rows={4} overlay={5}B sha256={6}..." -f $id, $meta.version, $meta.kind, $meta.level, $rows.Count, $osize, $osha.Substring(0, 12))
    }
}
foreach ($dir in @(Get-ChildItem -LiteralPath $packsDir -Directory | Sort-Object Name)) {
    if (-not $indexIds.Contains($dir.Name)) { Add-LpErr ("packs/{0} exists but is not listed in index.json" -f $dir.Name) }
}
if ($errors.Count -gt 0) { Write-Output ("verify: FAILED ({0} problem(s))" -f $errors.Count); exit 1 }
Write-Output ("verify: OK ({0} pack(s))" -f $indexIds.Count)
exit 0
