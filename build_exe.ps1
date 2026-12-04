$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$godot = Join-Path $root "godot\Godot_v4.7.2-stable_win64_console.exe"
$project = Join-Path $root "parabolan-dust"
$buildsDir = Join-Path $root "builds"
$outExe = Join-Path $buildsDir "ParabolanDust.exe"

if (-not (Test-Path $godot)) {
    throw "Godot binary not found at: $godot"
}

New-Item -ItemType Directory -Force -Path $buildsDir | Out-Null
Write-Host "Exporting ParabolanDust.exe..." -ForegroundColor Cyan
& $godot --headless --path $project --export-release "Windows Desktop" $outExe
if ($LASTEXITCODE -ne 0) {
    throw "Godot export failed with exit code $LASTEXITCODE"
}

$info = Get-Item $outExe
Write-Host ("Done: {0} ({1:N1} MB)" -f $info.FullName, ($info.Length / 1MB)) -ForegroundColor Green
