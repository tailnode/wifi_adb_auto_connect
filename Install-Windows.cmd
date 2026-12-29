@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0scripts\install.ps1"
set "rc=%errorlevel%"
pause
exit /b %rc%
