@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0build_linux_exe.ps1" %*
exit /b %ERRORLEVEL%
