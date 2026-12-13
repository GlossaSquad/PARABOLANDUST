param(
    [switch]$SkipExeBuild
)

$ErrorActionPreference = "Stop"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = Split-Path -Parent $scriptDir
$buildsDir = Join-Path $root "builds"
$exePath = Join-Path $buildsDir "ParabolanDust.exe"
$issPath = Join-Path $root "installer\ParabolanDust.iss"

$appVersion = "0.1.6-demo"
$versionFile = Join-Path $root "VERSION"
if (Test-Path $versionFile) {
    $appVersion = (Get-Content -Raw $versionFile).Trim()
}

if (-not $SkipExeBuild -and -not (Test-Path $exePath)) {
    Write-Host "Building ParabolanDust.exe first..." -ForegroundColor Cyan
    & (Join-Path $scriptDir "build_exe.ps1")
}
if (-not (Test-Path $exePath)) {
    throw "Missing $exePath. Run .\scripts\build_exe.ps1 first."
}

# Look for Inno Setup Compiler (ISCC.exe)
$iscc = $null
$cmdIscc = Get-Command iscc -ErrorAction SilentlyContinue
if ($cmdIscc) {
    $iscc = $cmdIscc.Source
} else {
    $candidates = @(
        "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
        "${env:ProgramFiles}\Inno Setup 6\ISCC.exe",
        "${env:LOCALAPPDATA}\Programs\Inno Setup 6\ISCC.exe"
    )
    foreach ($c in $candidates) {
        if ($c -and (Test-Path $c)) {
            $iscc = $c
            break
        }
    }
}

if ($iscc) {
    Write-Host "Compiling ParabolanDust-Setup.exe with Inno Setup ($iscc)..." -ForegroundColor Cyan
    & $iscc "/DAppVersion=$appVersion" $issPath
    if ($LASTEXITCODE -ne 0) {
        throw "Inno Setup compiler failed with exit code $LASTEXITCODE"
    }
    $setupExe = Join-Path $buildsDir "ParabolanDust-Setup.exe"
    if (-not (Test-Path $setupExe)) {
        throw "Expected installer missing at: $setupExe"
    }
    $info = Get-Item $setupExe
    Write-Host ("Done: {0} ({1:N1} MB)" -f $info.FullName, ($info.Length / 1MB)) -ForegroundColor Green
} else {
    Write-Host "Inno Setup (ISCC.exe) not found locally — packaging portable Windows installer ZIP instead..." -ForegroundColor Yellow
    $stageDir = Join-Path $buildsDir "_win_installer_stage"
    if (Test-Path $stageDir) { Remove-Item -Recurse -Force $stageDir }
    New-Item -ItemType Directory -Force -Path $stageDir | Out-Null
    Copy-Item $exePath (Join-Path $stageDir "ParabolanDust.exe") -Force
    Copy-Item (Join-Path $scriptDir "install_windows.bat") $stageDir -Force
    Copy-Item (Join-Path $scriptDir "install_windows.ps1") $stageDir -Force
    Copy-Item (Join-Path $root "VERSION") $stageDir -Force
    foreach ($f in @("LICENSE", "README.md")) {
        $p = Join-Path $root $f
        if (Test-Path $p) { Copy-Item $p $stageDir -Force }
    }
    $zipOut = Join-Path $buildsDir "ParabolanDust-Windows-Installer.zip"
    if (Test-Path $zipOut) { Remove-Item -Force $zipOut }
    Compress-Archive -Path (Join-Path $stageDir "*") -DestinationPath $zipOut -CompressionLevel Optimal
    Remove-Item -Recurse -Force $stageDir
    $zinfo = Get-Item $zipOut
    Write-Host ("Done: {0} ({1:N1} MB)" -f $zinfo.FullName, ($zinfo.Length / 1MB)) -ForegroundColor Green
    Write-Host "Tip: Install Inno Setup 6 (`winget install JRSoftware.InnoSetup`) and re-run .\scripts\build_installer.ps1 to compile single-file ParabolanDust-Setup.exe." -ForegroundColor DarkGray
}
