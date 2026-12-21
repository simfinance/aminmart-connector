@echo off
setlocal EnableExtensions

title Aminmart Connector - Installer

echo ============================================================
echo              AMINMART CONNECTOR INSTALLER v2
echo ============================================================
echo.
echo Installer ini akan memasang aplikasi dari awal:
echo 1. Mengunduh source terbaru dari GitHub branch main.
echo 2. Mengunduh dan mengekstrak Apache serta PHP.
echo 3. Memasang dependency Laravel.
echo 4. Membuat konfigurasi Laravel dan Apache.\necho 5. Memvalidasi konfigurasi Apache sebelum server dijalankan.
echo.
echo Persyaratan:
echo - Git for Windows dengan akses ke repository privat.
echo - Composer.
echo - Koneksi internet.
echo - Microsoft Visual C++ Redistributable x64 yang sesuai.
echo.
echo Installer tidak mengubah atau menjalankan MySQL maupun Apache XAMPP.
echo Port aplikasi tetap TCP 4514.
echo.

where git >nul 2>&1
if errorlevel 1 (
    echo [GAGAL] Git tidak ditemukan. Pasang Git for Windows terlebih dahulu.
    goto :failed
)

where composer >nul 2>&1
if errorlevel 1 (
    echo [GAGAL] Composer tidak ditemukan. Pasang Composer terlebih dahulu.
    goto :failed
)

set "DEFAULT_TARGET=%USERPROFILE%\AminmartConnector"
set "TARGET="

set /p "TARGET=Folder instalasi [%DEFAULT_TARGET%]: "
if not defined TARGET set "TARGET=%DEFAULT_TARGET%"

for %%I in ("%TARGET%") do set "TARGET=%%~fI"

if /I "%TARGET:~-1%"=="\" (
    echo [GAGAL] Folder tujuan tidak boleh berupa root drive.
    goto :failed
)

if /I "%TARGET%"=="%USERPROFILE%" (
    echo [GAGAL] Folder tujuan tidak boleh sama dengan folder profil Windows.
    goto :failed
)

if exist "%TARGET%" (
    echo.
    echo PERHATIAN: Folder berikut sudah ada dan akan DIHAPUS seluruhnya:
    echo %TARGET%
    echo Semua isi folder tersebut akan hilang, termasuk file yang bukan bagian aplikasi.
    echo Pastikan tidak ada data penting di dalamnya.
    echo.
    set "CONFIRM="
    set /p "CONFIRM=Ketik HAPUS untuk menghapus folder dan mengulang instalasi dari awal: "
    if /I not "%CONFIRM%"=="HAPUS" (
        echo Instalasi dibatalkan. Folder lama tidak diubah.
        goto :failed
    )

    rmdir /s /q "%TARGET%"
    if exist "%TARGET%" (
        echo [GAGAL] Folder lama tidak berhasil dihapus.
        goto :failed
    )
)

echo.
echo Folder instalasi: %TARGET%
echo.

for %%I in ("%TARGET%") do set "PARENT=%%~dpI"
if not exist "%PARENT%" mkdir "%PARENT%"
if errorlevel 1 goto :failed

echo [1/5] Mengunduh source aplikasi dari GitHub branch main...
git clone --depth 1 --branch main https://github.com/simfinance/aminmart-connector.git "%TARGET%"
if errorlevel 1 (
    echo.
    echo [GAGAL] Source aplikasi tidak dapat diunduh.
    echo Pastikan akun GitHub Anda memiliki akses ke repository privat
    echo dan Git Credential Manager sudah terautentikasi.
    goto :failed
)

cd /d "%TARGET%"
if errorlevel 1 goto :failed

echo.
echo [2/5] Mengunduh dan mengekstrak Apache serta PHP...
call "%TARGET%\deploy\windows\download-runtime.bat"
if errorlevel 1 goto :failed

set "PATH=%TARGET%\runtime\php;%PATH%"

echo.
echo [3/5] Menyiapkan file konfigurasi Laravel...
if not exist ".env" copy ".env.example" ".env" >nul
if errorlevel 1 goto :failed

set "SOURCE_PATH="
set /p "SOURCE_PATH=Masukkan folder database MyISAM POS (contoh D:\POS\INVENTORY): "
if not defined SOURCE_PATH (
    echo [GAGAL] Folder database POS wajib diisi.
    goto :failed
)

set "AMINMART_SOURCE_PATH=%SOURCE_PATH%"
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$p = (Resolve-Path -LiteralPath $env:AMINMART_SOURCE_PATH -ErrorAction Stop).Path; if (-not (Test-Path -LiteralPath (Join-Path $p 'djual.frm'))) { throw 'File djual.frm tidak ditemukan pada folder sumber.' }; $e = Get-Content -Raw '.env'; $e = $e -replace '(?m)^APP_ENV=.*$', 'APP_ENV=production'; $e = $e -replace '(?m)^APP_DEBUG=.*$', 'APP_DEBUG=false'; $e = $e -replace '(?m)^APP_URL=.*$', 'APP_URL=http://SERVER-LAN-IP:4514'; $e = $e -replace '(?m)^SESSION_DRIVER=.*$', 'SESSION_DRIVER=file'; $e = $e -replace '(?m)^CACHE_STORE=.*$', 'CACHE_STORE=file'; $e = $e -replace '(?m)^QUEUE_CONNECTION=.*$', 'QUEUE_CONNECTION=sync'; $e = $e -replace '(?m)^AMINMART_DATABASE_PATH=.*$', ('AMINMART_DATABASE_PATH="' + $p.Replace('\','/') + '"'); $e = $e -replace '(?m)^AMINMART_INDEX_PATH=.*$', 'AMINMART_INDEX_PATH=storage/app/aminmart/indexes'; Set-Content -Path '.env' -Value $e -Encoding UTF8"
if errorlevel 1 goto :failed

echo.
echo [4/5] Memasang dependency Laravel...
composer install --no-dev --prefer-dist --no-interaction --optimize-autoloader
if errorlevel 1 goto :failed

runtime\php\php.exe artisan key:generate --force
if errorlevel 1 goto :failed

echo.
echo [5/5] Membuat dan memvalidasi konfigurasi Apache...
call "%TARGET%\deploy\windows\install.bat"
if errorlevel 1 goto :failed

echo.
echo ============================================================
echo INSTALASI SELESAI
echo ============================================================
echo Lokasi aplikasi : %TARGET%
echo Alamat layanan : http://SERVER-LAN-IP:4514
echo Endpoint API   : http://SERVER-LAN-IP:4514/api/transaksi-cashless
echo.
echo Langkah berikutnya:
echo 1. Periksa AMINMART_DATABASE_PATH pada file .env.
echo 2. Pastikan Microsoft Visual C++ Redistributable x64 tersedia.
echo 3. Jalankan start.bat di folder deploy\windows untuk memulai layanan.
echo 4. Atur Windows Firewall agar port 4514 hanya terbuka untuk LAN tepercaya.
echo.
echo Installer tidak menjalankan server secara otomatis.
pause
exit /b 0

:failed
echo.
echo ============================================================
echo INSTALASI GAGAL - Periksa pesan di atas.
echo ============================================================
pause
exit /b 1
