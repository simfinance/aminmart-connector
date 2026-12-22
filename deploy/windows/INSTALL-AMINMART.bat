@echo off
setlocal EnableExtensions

title Aminmart Connector - Installer

for %%I in ("%~dp0..\..") do set "TARGET=%%~fI"

echo ============================================================
echo              AMINMART CONNECTOR INSTALLER
echo ============================================================
echo.
echo Paket aplikasi sudah dilengkapi dependency Laravel.
echo Lokasi aplikasi: %TARGET%
echo.
echo Persyaratan:
echo - Koneksi internet untuk mengunduh runtime Apache dan PHP.
echo - Hak Administrator (sudah diminta oleh installer utama).
echo.
echo Composer, Git, Node.js, dan akun GitHub tidak diperlukan.
echo Installer tidak mengubah atau menjalankan MySQL maupun Apache XAMPP.
echo Port aplikasi tetap TCP 4514.
echo.

if not exist "%TARGET%\artisan" (
    echo [GAGAL] File aplikasi Laravel tidak ditemukan.
    goto :failed
)

if not exist "%TARGET%\vendor\autoload.php" (
    echo [GAGAL] Dependency Laravel tidak ditemukan dalam paket.
    echo Silakan unduh ulang paket distribusi dari installer resmi.
    goto :failed
)

cd /d "%TARGET%"
if errorlevel 1 goto :failed

echo.
echo [1/5] Mengunduh dan mengekstrak Apache serta PHP...
call "%TARGET%\deploy\windows\download-runtime.bat"
if errorlevel 1 goto :failed

set "PATH=%TARGET%\runtime\php;%PATH%"

echo.
echo [2/5] Menyiapkan file konfigurasi Laravel...
if not exist ".env" copy ".env.example" ".env" >nul
if errorlevel 1 goto :failed

set "SOURCE_PATH=C:\xampp\mysql\data\INVENTORY"

if not exist "%SOURCE_PATH%\djual.frm" (
    echo.
    echo [PERINGATAN] File djual.frm tidak ditemukan di lokasi default:
    echo %SOURCE_PATH%
    echo.
    set "SOURCE_PATH="
    set /p "SOURCE_PATH=Masukkan lokasi folder MyISAM alternatif: "

    if not defined SOURCE_PATH (
        echo [GAGAL] Lokasi folder MyISAM alternatif belum diisi.
        goto :failed
    )
)

if not exist "%SOURCE_PATH%\djual.frm" (
    echo.
    echo [GAGAL] File djual.frm tidak ditemukan di:
    echo %SOURCE_PATH%
    goto :failed
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%TARGET%\deploy\windows\configure-environment.ps1" -SourcePath "%SOURCE_PATH%" -ProjectRoot "%TARGET%"
if errorlevel 1 goto :failed

echo.
echo [3/5] Membuat application key...
runtime\php\php.exe artisan key:generate --force
if errorlevel 1 goto :failed

echo.
echo [4/5] Membuat dan memvalidasi konfigurasi Apache...
call "%TARGET%\deploy\windows\install.bat"
if errorlevel 1 goto :failed

echo.
echo [5/5] Menjalankan Aminmart Connector secara otomatis...
call "%TARGET%\deploy\windows\start.bat"
if errorlevel 1 goto :failed

echo.
echo ============================================================
echo INSTALASI DAN STARTUP BERHASIL
echo ============================================================
echo Lokasi aplikasi : %TARGET%
echo Alamat layanan : http://IP-LAN-SERVER:4514
echo Endpoint API   : http://IP-LAN-SERVER:4514/api/transaksi-cashless
echo.
echo Apache dan PHP FastCGI sudah dijalankan.
exit /b 0

:failed
echo.
echo ============================================================
echo INSTALASI GAGAL - Pemulihan otomatis akan dijalankan oleh installer utama.
echo ============================================================
exit /b 1
