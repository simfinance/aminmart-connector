@echo off
setlocal EnableExtensions

title Aminmart Connector - Online Installer

echo ============================================================
echo              AMINMART CONNECTOR INSTALLER
echo ============================================================
echo.
echo Installer ini akan mengunduh source aplikasi dari GitHub,
echo mengekstrak paket, lalu menjalankan proses instalasi.
echo.
echo Persyaratan:
echo - Repository GitHub simfinance/aminmart-connector harus PUBLIC.
echo - Koneksi internet.
echo - Composer sudah terpasang dan dapat dipanggil dari CMD.
echo - Microsoft Visual C++ Redistributable x64.
echo.
echo Git dan akun GitHub tidak diperlukan.
echo MySQL dan Apache XAMPP/POS tidak akan dihentikan.
echo Port Aminmart Connector tetap TCP 4514.
echo.

set "DEFAULT_TARGET=%SystemDrive%\AminmartConnector"
set "TARGET="
set /p "TARGET=Folder instalasi [%DEFAULT_TARGET%]: "

if not defined TARGET set "TARGET=%DEFAULT_TARGET%"

set "AMINMART_TARGET=%TARGET%"

echo.
echo Lokasi instalasi: %AMINMART_TARGET%
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference = 'Stop'; $target = [System.IO.Path]::GetFullPath($env:AMINMART_TARGET); $parent = Split-Path -Parent $target; if (-not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }; $work = Join-Path $env:TEMP ('AminmartDownload-' + [guid]::NewGuid().ToString('N')); $stage = $target + '.installing'; $backup = $target + '.backup-' + (Get-Date -Format 'yyyyMMdd-HHmmss'); try { New-Item -ItemType Directory -Path $work -Force | Out-Null; $zip = Join-Path $work 'aminmart-connector.zip'; $extract = Join-Path $work 'extract'; $url = 'https://codeload.github.com/simfinance/aminmart-connector/zip/refs/heads/main'; Write-Host '[1/4] Mengunduh paket dari GitHub...'; Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing; Write-Host '[2/4] Mengekstrak paket...'; Expand-Archive -LiteralPath $zip -DestinationPath $extract -Force; $source = Get-ChildItem -LiteralPath $extract -Directory | Select-Object -First 1; if (-not $source -or -not (Test-Path -LiteralPath (Join-Path $source.FullName 'artisan'))) { throw 'Paket GitHub tidak berisi source Laravel yang valid.' }; if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }; New-Item -ItemType Directory -Path $stage -Force | Out-Null; Copy-Item -Path (Join-Path $source.FullName '*') -Destination $stage -Recurse -Force; if (-not (Test-Path -LiteralPath (Join-Path $stage 'artisan'))) { throw 'Persiapan source aplikasi gagal.' }; if (Test-Path -LiteralPath $target) { $oldStop = Join-Path $target 'deploy\windows\stop.ps1'; if (Test-Path -LiteralPath (Join-Path $target 'artisan')) { if (-not (Test-Path -LiteralPath $oldStop)) { throw 'Folder instalasi lama tidak memiliki stop.ps1. Folder tidak akan ditimpa demi keamanan.' }; Write-Host '[3/4] Menghentikan hanya layanan Aminmart Connector versi lama...'; & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $oldStop -PackageRoot $target; if ($LASTEXITCODE -ne 0) { throw 'Layanan versi lama gagal dihentikan. Folder lama tidak diubah.' } }; Write-Host ('Mencadangkan folder yang sudah ada ke: ' + $backup); Move-Item -LiteralPath $target -Destination $backup }; Move-Item -LiteralPath $stage -Destination $target; Write-Host '[4/4] Source aplikasi berhasil disiapkan.'; Write-Host ('Folder instalasi: ' + $target) } catch { if ((Test-Path -LiteralPath $stage) -and -not (Test-Path -LiteralPath $target)) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue }; Write-Error $_; exit 1 } finally { if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue } }";
if errorlevel 1 (
    echo.
    echo [GAGAL] Download atau persiapan source aplikasi gagal.
    echo Pastikan repository sudah PUBLIC dan koneksi internet tersedia.
    pause
    exit /b 1
)

set "TARGET=%AMINMART_TARGET%"

if not exist "%TARGET%\deploy\windows\INSTALL-AMINMART.bat" (
    echo [GAGAL] File installer aplikasi tidak ditemukan.
    pause
    exit /b 1
)

echo.
echo Source aplikasi berhasil disiapkan.
echo Menjalankan proses instalasi Aminmart Connector...
echo.

call "%TARGET%\deploy\windows\INSTALL-AMINMART.bat"
set "INSTALL_RESULT=%ERRORLEVEL%"

if not "%INSTALL_RESULT%"=="0" (
    echo.
    echo Instalasi belum selesai. Periksa pesan error di atas.
    pause
    exit /b %INSTALL_RESULT%
)

echo.
echo ============================================================
echo INSTALASI AMINMART CONNECTOR SELESAI
echo ============================================================
pause
exit /b 0
