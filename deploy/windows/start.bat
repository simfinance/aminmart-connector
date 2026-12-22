@echo off
setlocal

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0start.ps1"

if errorlevel 1 (
    echo.
    echo Aminmart Connector failed to start.
    exit /b 1
)

exit /b 0
