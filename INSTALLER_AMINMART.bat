@echo off
setlocal EnableExtensions

title Aminmart Connector - Online Installer

echo ============================================================
echo              AMINMART CONNECTOR INSTALLER
echo ============================================================
echo.
echo Installer akan mengunduh paket produksi siap pakai dari GitHub.
echo Composer, Git, Node.js, dan akun GitHub tidak diperlukan.
echo.
echo Persyaratan:
echo - Windows PowerShell.
echo - Koneksi internet.
echo - Microsoft Visual C++ Redistributable x64 yang sesuai.
echo.
echo Runtime dan dependency aplikasi akan disiapkan di folder Aminmart Connector.
echo Apache/PHP XAMPP dan layanan POS yang sudah berjalan tidak dihentikan.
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

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference = 'Stop'; $target = [System.IO.Path]::GetFullPath($env:AMINMART_TARGET); $parent = Split-Path -Parent $target; if (-not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }; $work = Join-Path $env:TEMP ('AminmartDownload-' + [guid]::NewGuid().ToString('N')); $stage = $target + '.installing'; $backup = $target + '.backup-' + (Get-Date -Format 'yyyyMMdd-HHmmss'); try { New-Item -ItemType Directory -Path $work -Force | Out-Null; $zip = Join-Path $work 'AminmartConnector-Windows.zip'; $extract = Join-Path $work 'extract'; $url = 'https://github.com/simfinance/aminmart-connector/releases/download/windows-latest/AminmartConnector-Windows.zip'; Write-Host '[1/4] Mengunduh paket produksi dari GitHub Releases...'; Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing; Write-Host '[2/4] Mengekstrak paket...'; Expand-Archive -LiteralPath $zip -DestinationPath $extract -Force; $source = $extract; if (-not (Test-Path -LiteralPath (Join-Path $source 'artisan'))) { $candidate = Get-ChildItem -LiteralPath $extract -Directory | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'artisan') } | Select-Object -First 1; if ($candidate) { $source = $candidate.FullName } }; if (-not (Test-Path -LiteralPath (Join-Path $source 'artisan'))) { throw 'Paket tidak berisi source Laravel yang valid.' }; if (-not (Test-Path -LiteralPath (Join-Path $source 'vendor\autoload.php'))) { throw 'Dependency vendor tidak ditemukan. Paket build belum lengkap.' }; if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }; New-Item -ItemType Directory -Path $stage -Force | Out-Null; Get-ChildItem -LiteralPath $source -Force | Copy-Item -Destination $stage -Recurse -Force; if (Test-Path -LiteralPath $target) { $oldStop = Join-Path $target 'deploy\windows\stop.ps1'; if (Test-Path -LiteralPath (Join-Path $target 'artisan')) { if (-not (Test-Path -LiteralPath $oldStop)) { throw 'Folder instalasi lama tidak memiliki stop.ps1. Folder tidak akan ditimpa demi keamanan.' }; Write-Host '[3/4] Menghentikan hanya layanan Aminmart Connector versi lama...'; & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $oldStop -PackageRoot $target; if ($LASTEXITCODE -ne 0) { throw 'Layanan versi lama gagal dihentikan. Folder lama tidak diubah.' } }; Write-Host ('Mencadangkan folder yang sudah ada ke: ' + $backup); Move-Item -LiteralPath $target -Destination $backup }; Move-Item -LiteralPath $stage -Destination $target; Write-Host '[4/4] Paket produksi berhasil disiapkan.'; Write-Host ('Folder instalasi: ' + $target) } catch { if ((Test-Path -LiteralPath $stage) -and -not (Test-Path -LiteralPath $target)) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue }; Write-Error $_; exit 1 } finally { if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue } }";
if errorlevel 1 (
    echo.
    echo [GAGAL] Download atau persiapan paket gagal.
    echo Pastikan GitHub Release Windows terbaru sudah berhasil dibangun.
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
echo Paket produksi berhasil disiapkan.
echo Menjalankan konfigurasi instalasi...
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
