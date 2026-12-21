@echo off
setlocal EnableExtensions

title Aminmart Connector - Cleanup

echo ============================================================
echo          PEMBERSIHAN AMINMART CONNECTOR
echo ============================================================
echo.
echo Tool ini menghapus instalasi Aminmart Connector yang dipilih,
echo termasuk .env, runtime Apache/PHP, cache, dan log.
echo XAMPP, MySQL, dan data POS di luar folder instalasi tidak disentuh.
echo.

set "DEFAULT_TARGET=%SystemDrive%\AminmartConnector"
set "TARGET="
set /p "TARGET=Folder instalasi [%DEFAULT_TARGET%]: "

if not defined TARGET set "TARGET=%DEFAULT_TARGET%"

echo.
echo Target: %TARGET%
echo.

set "REMOVE_BACKUPS="
set /p "REMOVE_BACKUPS=Hapus juga folder backup Aminmart Connector yang cocok? (Y/N): "

set "SCRIPT=%~dp0cleanup-installation.ps1"

if not exist "%SCRIPT%" (
    echo [GAGAL] cleanup-installation.ps1 tidak ditemukan.
    pause
    exit /b 1
)

if /I "%REMOVE_BACKUPS%"=="Y" (
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" -TargetPath "%TARGET%" -RemoveBackups
) else (
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" -TargetPath "%TARGET%"
)

if errorlevel 1 (
    echo.
    echo [GAGAL] Pembersihan belum selesai. Periksa pesan di atas.
    pause
    exit /b 1
)

echo.
echo Pembersihan selesai.
pause
exit /b 0
