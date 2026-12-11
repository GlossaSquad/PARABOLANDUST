param(
    [string]$InstallDir = (Join-Path $env:LOCALAPPDATA "Programs\ParabolanDust"),
    [switch]$KeepExistingSave,
    [switch]$NoDesktopShortcut,
    [switch]$NoLaunch
)

$ErrorActionPreference = "Stop"
$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path

# Locate ParabolanDust.exe either alongside this script or in builds\
$sourceExe = Join-Path $scriptRoot "ParabolanDust.exe"
if (-not (Test-Path $sourceExe)) {
    $sourceExe = Join-Path $scriptRoot "builds\ParabolanDust.exe"
}
if (-not (Test-Path $sourceExe)) {
    $buildScript = Join-Path $scriptRoot "build_exe.ps1"
    if (Test-Path $buildScript) {
        Write-Host "ParabolanDust.exe not found yet; building it first..." -ForegroundColor Cyan
        & $buildScript
        $sourceExe = Join-Path $scriptRoot "builds\ParabolanDust.exe"
    }
}
if (-not (Test-Path $sourceExe)) {
    throw "ParabolanDust.exe not found. Place ParabolanDust.exe next to install_windows.ps1 or run build_exe.bat first."
}

$appVersion = "0.1.6-demo"
$versionFile = Join-Path $scriptRoot "VERSION"
if (Test-Path $versionFile) {
    $appVersion = (Get-Content -Raw $versionFile).Trim()
}

Write-Host "Installing Parabolan Dust ($appVersion) to $InstallDir..." -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null

$destExe = Join-Path $InstallDir "ParabolanDust.exe"
Copy-Item -Path $sourceExe -Destination $destExe -Force
foreach ($extra in @("LICENSE", "README.md")) {
    $srcExtra = Join-Path $scriptRoot $extra
    if (Test-Path $srcExtra) {
        Copy-Item -Path $srcExtra -Destination (Join-Path $InstallDir $extra) -Force
    }
}

# Initialize fresh per-PC DB (loops, characters, clues, tablet carvings, tutorial)
$userDataDir = Join-Path $env:APPDATA "Godot\app_userdata\ParabolanDust"
New-Item -ItemType Directory -Force -Path $userDataDir | Out-Null

if (-not $KeepExistingSave) {
    $staleFiles = @(
        "parabolan_player_save.json",
        "parabolan_player_save.json.bak",
        "parabolan_player_save.json.tmp",
        "parabolan_player_tutorial.json",
        "parabolan_player_tutorial.json.bak",
        "parabolan_player_tutorial.json.tmp",
        "save_profile.json",
        "save_profile.json.bak",
        "tutorial_machine.json"
    )
    foreach ($sf in $staleFiles) {
        $p = Join-Path $userDataDir $sf
        if (Test-Path $p) {
            Remove-Item -Force $p
        }
    }
}

$installId = [guid]::NewGuid().ToString()
$manifest = @{
    version          = 1
    app_version      = $appVersion
    install_id       = $installId
    installed_at_utc = (Get-Date).ToUniversalTime().ToString("o")
    fresh_db         = (-not $KeepExistingSave)
} | ConvertTo-Json -Depth 4

Set-Content -Path (Join-Path $InstallDir "install_manifest.json") -Value $manifest -Encoding UTF8
Set-Content -Path (Join-Path $userDataDir "install_manifest.json") -Value $manifest -Encoding UTF8

# Write uninstaller script
$uninstallBat = Join-Path $InstallDir "Uninstall_ParabolanDust.bat"
$uninstallContent = @"
@echo off
echo Uninstalling Parabolan Dust...
if exist "%APPDATA%\Microsoft\Windows\Start Menu\Programs\Parabolan Dust.lnk" del /q "%APPDATA%\Microsoft\Windows\Start Menu\Programs\Parabolan Dust.lnk"
if exist "%USERPROFILE%\Desktop\Parabolan Dust.lnk" del /q "%USERPROFILE%\Desktop\Parabolan Dust.lnk"
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\ParabolanDust" /f >nul 2>&1
set /p PURGE=Remove saved loops, characters and settings on this PC? [y/N]: 
if /i "%PURGE%"=="y" rmdir /s /q "%APPDATA%\Godot\app_userdata\ParabolanDust" 2>nul
echo Removing program files...
start "" /b cmd /c "timeout /t 2 /nobreak >nul & rmdir /s /q ""%~dp0"""
exit /b 0
"@
Set-Content -Path $uninstallBat -Value $uninstallContent -Encoding ASCII

# Create Start Menu & Desktop shortcuts
$wsh = New-Object -ComObject WScript.Shell
$startMenuLnk = Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs\Parabolan Dust.lnk"
$scStart = $wsh.CreateShortcut($startMenuLnk)
$scStart.TargetPath = $destExe
$scStart.WorkingDirectory = $InstallDir
$scStart.Description = "Parabolan Dust"
$scStart.Save()

if (-not $NoDesktopShortcut) {
    $desktopDir = [Environment]::GetFolderPath("Desktop")
    if (-not [string]::IsNullOrWhiteSpace($desktopDir) -and (Test-Path $desktopDir)) {
        $scDesk = $wsh.CreateShortcut((Join-Path $desktopDir "Parabolan Dust.lnk"))
        $scDesk.TargetPath = $destExe
        $scDesk.WorkingDirectory = $InstallDir
        $scDesk.Description = "Parabolan Dust"
        $scDesk.Save()
    }
}

# Register in Windows Installed Apps (per-user, no admin required)
$regPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\ParabolanDust"
New-Item -Path $regPath -Force | Out-Null
Set-ItemProperty -Path $regPath -Name "DisplayName" -Value "Parabolan Dust"
Set-ItemProperty -Path $regPath -Name "DisplayVersion" -Value $appVersion
Set-ItemProperty -Path $regPath -Name "Publisher" -Value "GlossaSquad"
Set-ItemProperty -Path $regPath -Name "InstallLocation" -Value $InstallDir
Set-ItemProperty -Path $regPath -Name "DisplayIcon" -Value $destExe
Set-ItemProperty -Path $regPath -Name "UninstallString" -Value "`"$uninstallBat`""
Set-ItemProperty -Path $regPath -Name "NoModify" -Value 1 -Type DWord
Set-ItemProperty -Path $regPath -Name "NoRepair" -Value 1 -Type DWord

Write-Host ""
Write-Host "Parabolan Dust installed successfully!" -ForegroundColor Green
Write-Host "  Install Dir : $InstallDir"
Write-Host "  Fresh DB ID : $installId"
Write-Host "  Start Menu  : Parabolan Dust"

if (-not $NoLaunch) {
    Start-Process -FilePath $destExe -WorkingDirectory $InstallDir
}
