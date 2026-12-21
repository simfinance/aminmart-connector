@echo off
setlocal

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0download-runtime.ps1"

if errorlevel 1 (
    echo.
    echo Pengunduhan atau pemasangan runtime gagal.
    pause
    exit /b 1
)

echo.
echo Runtime Apache dan PHP berhasil dipasang.
pause
