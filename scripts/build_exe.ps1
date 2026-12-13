$ErrorActionPreference = "Stop"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = Split-Path -Parent $scriptDir
$godot = Join-Path $root "godot\Godot_v4.7.2-stable_win64_console.exe"
$project = Join-Path $root "parabolan-dust"
$buildsDir = Join-Path $root "builds"
$outExe = Join-Path $buildsDir "ParabolanDust.exe"

if (-not (Test-Path $godot)) {
    throw "Godot binary not found at: $godot"
}

$tplDir = Join-Path $env:APPDATA "Godot\export_templates\4.7.2.stable"
$tplRel = Join-Path $tplDir "windows_release_x86_64.exe"
$tplDbg = Join-Path $tplDir "windows_debug_x86_64.exe"
if (-not (Test-Path $tplRel) -or -not (Test-Path $tplDbg)) {
    Write-Host "Fetching Godot 4.7.2 Windows export templates..." -ForegroundColor Cyan
    python (Join-Path $root "tools\fetch_export_templates.py") --target windows
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to fetch Windows export templates (exit code $LASTEXITCODE)"
    }
}

New-Item -ItemType Directory -Force -Path $buildsDir | Out-Null
Write-Host "Exporting ParabolanDust.exe..." -ForegroundColor Cyan
& $godot --headless --path $project --export-release "Windows Desktop" $outExe
if ($LASTEXITCODE -ne 0) {
    throw "Godot export failed with exit code $LASTEXITCODE"
}
if (-not (Test-Path $outExe)) {
    throw "Expected Windows executable missing at: $outExe"
}

$info = Get-Item $outExe
Write-Host ("Done: {0} ({1:N1} MB)" -f $info.FullName, ($info.Length / 1MB)) -ForegroundColor Green
