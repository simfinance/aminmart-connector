@echo off
setlocal EnableExtensions EnableDelayedExpansion

title Aminmart Connector - Online Installer

:: Elevate once so the installer can install Microsoft prerequisites.
set "IS_ADMIN="
for /f %%A in ('powershell.exe -NoProfile -Command "$identity = [Security.Principal.WindowsIdentity]::GetCurrent(); $principal = New-Object Security.Principal.WindowsPrincipal($identity); if ($principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { 'YES' } else { 'NO' }"') do set "IS_ADMIN=%%A"

if /I not "%IS_ADMIN%"=="YES" (
    echo Meminta hak Administrator untuk memasang prerequisite resmi Microsoft...
    powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo ============================================================
echo              AMINMART CONNECTOR INSTALLER
echo ============================================================
echo.
echo Installer akan mengunduh paket produksi resmi dan memeriksa SHA-256.
echo Composer, Git, Node.js, dan akun GitHub tidak diperlukan.
echo.
echo Persyaratan:
echo - Windows PowerShell.
echo - Koneksi internet.
echo - Hak Administrator untuk memasang prerequisite Windows secara otomatis.
echo.
echo Apache/PHP XAMPP dan layanan POS yang sudah berjalan tidak dihentikan.
echo Port Aminmart Connector tetap TCP 4514.
echo.

set "DEFAULT_TARGET=%SystemDrive%\AminmartConnector"
set "TARGET="
set /p "TARGET=Folder instalasi [%DEFAULT_TARGET%]: "

if not defined TARGET set "TARGET=%DEFAULT_TARGET%"

echo.
echo Lokasi instalasi: %TARGET%
echo.

set "PREPARE_SCRIPT=%TEMP%\AminmartPrepare-%RANDOM%-%RANDOM%.ps1"
set "AMINMART_PREPARE_SCRIPT=%PREPARE_SCRIPT%"

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/simfinance/aminmart-connector/main/deploy/windows/prepare-installation.ps1' -OutFile $env:AMINMART_PREPARE_SCRIPT -UseBasicParsing"
if errorlevel 1 (
    echo.
    echo [GAGAL] Skrip persiapan instalasi tidak dapat diunduh.
    pause
    exit /b 1
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%PREPARE_SCRIPT%" -TargetPath "%TARGET%"
set "PREPARE_RESULT=%ERRORLEVEL%"
del "%PREPARE_SCRIPT%" >nul 2>&1

if not "%PREPARE_RESULT%"=="0" (
    echo.
    echo [GAGAL] Paket tidak dapat disiapkan. Instalasi lama tidak akan ditimpa.
    pause
    exit /b %PREPARE_RESULT%
)

for %%I in ("%TARGET%") do set "TARGET=%%~fI"

if not exist "%TARGET%\deploy\windows\INSTALL-AMINMART.bat" (
    echo [GAGAL] File installer aplikasi tidak ditemukan.
    pause
    exit /b 1
)

echo.
echo Paket produksi berhasil disiapkan.
echo Menjalankan konfigurasi instalasi...
echo.

call "%TARGET%\deploy\windows\INSTALL-AMINMART.bat"
set "INSTALL_RESULT=%ERRORLEVEL%"

if not "%INSTALL_RESULT%"=="0" (
    echo.
    echo Instalasi gagal. Menjalankan pemulihan otomatis...
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%TARGET%\deploy\windows\recover-installation.ps1" -TargetPath "%TARGET%"
    set "RECOVERY_RESULT=!ERRORLEVEL!"
    if not "!RECOVERY_RESULT!"=="0" (
        echo [PERINGATAN] Pemulihan otomatis tidak tuntas. Log disimpan di folder induk instalasi.
    )
    echo.
    echo Instalasi belum selesai. Periksa log recovery sebelum mencoba kembali.
    pause
    exit /b %INSTALL_RESULT%
)

echo.
echo ============================================================
echo INSTALASI AMINMART CONNECTOR SELESAI
echo ============================================================
pause
exit /b 0
