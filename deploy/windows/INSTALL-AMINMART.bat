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
echo - Microsoft Visual C++ Redistributable x64 yang sesuai.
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
echo [1/4] Mengunduh dan mengekstrak Apache serta PHP...
call "%TARGET%\deploy\windows\download-runtime.bat"
if errorlevel 1 goto :failed

set "PATH=%TARGET%\runtime\php;%PATH%"

echo.
echo [2/4] Menyiapkan file konfigurasi Laravel...
if not exist ".env" copy ".env.example" ".env" >nul
if errorlevel 1 goto :failed

set "SOURCE_PATH="
set /p "SOURCE_PATH=Masukkan folder database MyISAM POS (contoh D:\POS\INVENTORY): "
if not defined SOURCE_PATH (
    echo [GAGAL] Folder database POS wajib diisi.
    goto :failed
)

set "AMINMART_SOURCE_PATH=%SOURCE_PATH%"
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$p = (Resolve-Path -LiteralPath $env:AMINMART_SOURCE_PATH -ErrorAction Stop).Path; if (-not (Test-Path -LiteralPath (Join-Path $p 'djual.frm'))) { throw 'File djual.frm tidak ditemukan pada folder sumber.' }; $route = Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue | Sort-Object RouteMetric | Select-Object -First 1; $ip = if ($route) { Get-NetIPAddress -InterfaceIndex $route.InterfaceIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object { $_.IPAddress -notlike '169.254.*' -and $_.IPAddress -ne '127.0.0.1' } | Select-Object -First 1 -ExpandProperty IPAddress }; if (-not $ip) { throw 'IPv4 LAN server tidak ditemukan. Periksa konfigurasi jaringan Windows.' }; $e = Get-Content -Raw '.env'; $e = $e -replace '(?m)^APP_ENV=.* $e = $e -replace '(?m)^SESSION_DRIVER=.*$', 'SESSION_DRIVER=file'; $e = $e -replace '(?m)^CACHE_STORE=.*$', 'CACHE_STORE=file'; $e = $e -replace '(?m)^QUEUE_CONNECTION=.*$', 'QUEUE_CONNECTION=sync'; $e = $e -replace '(?m)^AMINMART_DATABASE_PATH=.*$', ('AMINMART_DATABASE_PATH=' + [char]34 + $p.Replace('\','/') + [char]34); $e = $e -replace '(?m)^AMINMART_INDEX_PATH=.*$', 'AMINMART_INDEX_PATH=storage/app/aminmart/indexes'; Set-Content -Path '.env' -Value $e -Encoding UTF8"
if errorlevel 1 goto :failed

echo.
echo [3/4] Membuat application key...
runtime\php\php.exe artisan key:generate --force
if errorlevel 1 goto :failed

echo.
echo [4/4] Membuat dan memvalidasi konfigurasi Apache...
call "%TARGET%\deploy\windows\install.bat"
if errorlevel 1 goto :failed

echo.
echo ============================================================
echo INSTALASI SELESAI
echo ============================================================
echo Lokasi aplikasi : %TARGET%
echo Alamat layanan : http://IP-LAN-SERVER:4514 (gunakan IPv4 server)
echo Endpoint API   : http://SERVER-LAN-IP:4514/api/transaksi-cashless
echo.
echo Jalankan start.bat di folder deploy\windows untuk memulai layanan.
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
, 'APP_ENV=production'; $e = $e -replace '(?m)^APP_DEBUG=.* $e = $e -replace '(?m)^SESSION_DRIVER=.*$', 'SESSION_DRIVER=file'; $e = $e -replace '(?m)^CACHE_STORE=.*$', 'CACHE_STORE=file'; $e = $e -replace '(?m)^QUEUE_CONNECTION=.*$', 'QUEUE_CONNECTION=sync'; $e = $e -replace '(?m)^AMINMART_DATABASE_PATH=.*$', ('AMINMART_DATABASE_PATH=' + [char]34 + $p.Replace('\','/') + [char]34); $e = $e -replace '(?m)^AMINMART_INDEX_PATH=.*$', 'AMINMART_INDEX_PATH=storage/app/aminmart/indexes'; Set-Content -Path '.env' -Value $e -Encoding UTF8"
if errorlevel 1 goto :failed

echo.
echo [3/4] Membuat application key...
runtime\php\php.exe artisan key:generate --force
if errorlevel 1 goto :failed

echo.
echo [4/4] Membuat dan memvalidasi konfigurasi Apache...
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
echo Jalankan start.bat di folder deploy\windows untuk memulai layanan.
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
, 'APP_DEBUG=false'; $e = $e -replace '(?m)^APP_URL=.* $e = $e -replace '(?m)^SESSION_DRIVER=.*$', 'SESSION_DRIVER=file'; $e = $e -replace '(?m)^CACHE_STORE=.*$', 'CACHE_STORE=file'; $e = $e -replace '(?m)^QUEUE_CONNECTION=.*$', 'QUEUE_CONNECTION=sync'; $e = $e -replace '(?m)^AMINMART_DATABASE_PATH=.*$', ('AMINMART_DATABASE_PATH=' + [char]34 + $p.Replace('\','/') + [char]34); $e = $e -replace '(?m)^AMINMART_INDEX_PATH=.*$', 'AMINMART_INDEX_PATH=storage/app/aminmart/indexes'; Set-Content -Path '.env' -Value $e -Encoding UTF8"
if errorlevel 1 goto :failed

echo.
echo [3/4] Membuat application key...
runtime\php\php.exe artisan key:generate --force
if errorlevel 1 goto :failed

echo.
echo [4/4] Membuat dan memvalidasi konfigurasi Apache...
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
echo Jalankan start.bat di folder deploy\windows untuk memulai layanan.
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
, ('APP_URL=http://' + $ip + ':4514'); $e = $e -replace '(?m)^SESSION_DRIVER=.*$', 'SESSION_DRIVER=file'; $e = $e -replace '(?m)^CACHE_STORE=.*$', 'CACHE_STORE=file'; $e = $e -replace '(?m)^QUEUE_CONNECTION=.*$', 'QUEUE_CONNECTION=sync'; $e = $e -replace '(?m)^AMINMART_DATABASE_PATH=.*$', ('AMINMART_DATABASE_PATH=' + [char]34 + $p.Replace('\','/') + [char]34); $e = $e -replace '(?m)^AMINMART_INDEX_PATH=.*$', 'AMINMART_INDEX_PATH=storage/app/aminmart/indexes'; Set-Content -Path '.env' -Value $e -Encoding UTF8"
if errorlevel 1 goto :failed

echo.
echo [3/4] Membuat application key...
runtime\php\php.exe artisan key:generate --force
if errorlevel 1 goto :failed

echo.
echo [4/4] Membuat dan memvalidasi konfigurasi Apache...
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
echo Jalankan start.bat di folder deploy\windows untuk memulai layanan.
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
