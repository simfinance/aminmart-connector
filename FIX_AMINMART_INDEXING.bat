@echo off
setlocal EnableExtensions

title Aminmart Connector - Index Builder

set "APP_ROOT=C:\AminmartConnector"
set "PHP_EXE=%APP_ROOT%\runtime\php\php.exe"
set "STOP_SCRIPT=%APP_ROOT%\deploy\windows\stop.ps1"
set "START_BAT=%APP_ROOT%\deploy\windows\start.bat"
set "INDEX_LOG=%APP_ROOT%\logs\index-build-manual.log"

echo ============================================================
echo          AMINMART CONNECTOR - INDEX BUILDER
echo ============================================================
echo.
echo Lokasi instalasi yang diperiksa:
echo %APP_ROOT%
echo.

if not exist "%APP_ROOT%\artisan" (
    echo [GAGAL] Instalasi Aminmart Connector tidak ditemukan.
    echo Lokasi yang diharapkan: C:\AminmartConnector
    goto :failed
)

if not exist "%APP_ROOT%\vendor\autoload.php" (
    echo [GAGAL] Dependency Laravel tidak ditemukan.
    goto :failed
)

if not exist "%PHP_EXE%" (
    echo [GAGAL] PHP runtime Aminmart Connector tidak ditemukan.
    goto :failed
)

if not exist "%STOP_SCRIPT%" (
    echo [GAGAL] Skrip penghentian layanan tidak ditemukan.
    goto :failed
)

if not exist "%START_BAT%" (
    echo [GAGAL] Skrip startup layanan tidak ditemukan.
    goto :failed
)

if not exist "%APP_ROOT%\logs" mkdir "%APP_ROOT%\logs"

echo [1/4] Menghentikan sementara layanan Aminmart Connector...
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%STOP_SCRIPT%"
if errorlevel 1 (
    echo [GAGAL] Layanan tidak berhasil dihentikan dengan aman.
    echo Indexing dibatalkan.
    goto :failed
)

echo.
echo [2/4] Menjalankan indexing melalui PHP CLI...
echo Log indexing: %INDEX_LOG%
echo.
set "PHPRC=%APP_ROOT%\runtime\php\php.ini"

pushd "%APP_ROOT%"
"%PHP_EXE%" artisan aminmart:index --no-interaction > "%INDEX_LOG%" 2>&1
set "INDEX_EXIT_CODE=%ERRORLEVEL%"
popd

if not "%INDEX_EXIT_CODE%"=="0" (
    echo.
    echo [GAGAL] Indexing tidak berhasil. Exit code: %INDEX_EXIT_CODE%
    echo Periksa log:
    echo %INDEX_LOG%
    goto :restart_after_failure
)

echo.
echo [3/4] Indexing berhasil. Menjalankan kembali layanan...
call "%START_BAT%"
if errorlevel 1 (
    echo.
    echo [PERINGATAN] Indexing berhasil, tetapi layanan gagal dijalankan kembali.
    echo Periksa log startup di folder logs.
    goto :failed
)

echo.
echo [4/4] Selesai.
echo ============================================================
echo INDEXING BERHASIL
echo ============================================================
echo Index dJual sudah tersedia atau sebelumnya sudah valid.
echo Log: %INDEX_LOG%
exit /b 0

:restart_after_failure
echo.
echo [3/4] Mencoba menjalankan kembali layanan setelah indexing gagal...
call "%START_BAT%"
if errorlevel 1 (
    echo [PERINGATAN] Layanan juga gagal dijalankan kembali.
)

:failed
echo.
echo Proses tidak selesai dengan sukses.
echo File sumber POS tidak diubah oleh script ini.
echo.
exit /b 1
