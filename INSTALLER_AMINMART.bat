@echo off
setlocal EnableExtensions

title Aminmart Connector - Online Installer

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
echo - Microsoft Visual C++ Redistributable x64 yang sesuai.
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

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0deploy\windows\prepare-installation.ps1" -TargetPath "%TARGET%"
if errorlevel 1 (
    echo.
    echo [GAGAL] Paket tidak dapat disiapkan. Instalasi lama tidak akan ditimpa.
    pause
    exit /b 1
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
    echo Instalasi belum selesai. Backup instalasi sebelumnya, jika ada,
    echo tetap disimpan dengan akhiran .backup-tanggal.
    pause
    exit /b %INSTALL_RESULT%
)

echo.
echo ============================================================
echo INSTALASI AMINMART CONNECTOR SELESAI
echo ============================================================
pause
exit /b 0
