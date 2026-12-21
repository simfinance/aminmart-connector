@echo off
setlocal EnableExtensions

title Aminmart Connector - Cleanup v2

echo ============================================================
echo          PEMBERSIHAN AMINMART CONNECTOR v2
echo ============================================================
echo.
echo Tool ini menghapus folder instalasi yang dipilih, termasuk
echo .env, runtime Apache/PHP, cache, dan log.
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

set "SCRIPT=%TEMP%\AminmartCleanup-%RANDOM%-%RANDOM%.ps1"
set "AMINMART_CLEANUP_SCRIPT=%SCRIPT%"

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/simfinance/aminmart-connector/be1a24997a22f15008a710464b79570083b5e399/deploy/windows/cleanup-installation.ps1' -OutFile $env:AMINMART_CLEANUP_SCRIPT -UseBasicParsing"
if errorlevel 1 (
    echo [GAGAL] Skrip pembersihan versi terbaru tidak dapat diunduh.
    pause
    exit /b 1
)

if /I "%REMOVE_BACKUPS%"=="Y" (
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" -TargetPath "%TARGET%" -RemoveBackups
) else (
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" -TargetPath "%TARGET%"
)

set "RESULT=%ERRORLEVEL%"
del "%SCRIPT%" >nul 2>&1

if not "%RESULT%"=="0" (
    echo.
    echo [GAGAL] Pembersihan belum selesai. Periksa pesan di atas.
    pause
    exit /b %RESULT%
)

echo.
echo Pembersihan selesai.
pause
exit /b 0
