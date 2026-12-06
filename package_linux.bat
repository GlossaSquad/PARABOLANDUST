@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0package_linux.ps1" %*
exit /b %ERRORLEVEL%
