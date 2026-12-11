@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install_windows.ps1" %*
if errorlevel 1 (
    echo.
    echo Installation failed. Press any key to exit.
    pause >nul
    exit /b 1
)
