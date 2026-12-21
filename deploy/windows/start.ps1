param(
    [string]$PackageRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
)

$ErrorActionPreference = "Stop"

$root = [System.IO.Path]::GetFullPath($PackageRoot)
$phpRoot = Join-Path $root "runtime\php"
$apacheRoot = Join-Path $root "runtime\apache"
$phpCgi = Join-Path $phpRoot "php-cgi.exe"
$httpd = Join-Path $apacheRoot "bin\httpd.exe"
$apacheConfig = Join-Path $apacheRoot "conf\httpd.conf"
$logsRoot = Join-Path $root "logs"
$stateRoot = Join-Path $root "runtime\state"
$phpPidFile = Join-Path $stateRoot "php-cgi.pid"
$apachePidFile = Join-Path $apacheRoot "logs\httpd.pid"
$phpStdout = Join-Path $logsRoot "php-fastcgi-output.log"
$phpStderr = Join-Path $logsRoot "php-fastcgi-error.log"
$apacheStdout = Join-Path $logsRoot "apache-start-output.log"
$apacheStderr = Join-Path $logsRoot "apache-start-error.log"

New-Item -ItemType Directory -Force -Path $logsRoot, $stateRoot | Out-Null

if (-not (Test-Path $phpCgi))
{
    throw "PHP FastCGI executable tidak ditemukan: $phpCgi"
}

if (-not (Test-Path $httpd))
{
    throw "Apache executable tidak ditemukan: $httpd"
}

if (-not (Test-Path $apacheConfig))
{
    throw "Konfigurasi Apache tidak ditemukan. Jalankan install.bat terlebih dahulu."
}

function Get-OwnedProcess
{
    param(
        [string]$ExecutablePath,
        [string]$RequiredCommandLine
    )

    $expectedPath = [System.IO.Path]::GetFullPath($ExecutablePath)
    $processName = [System.IO.Path]::GetFileName($ExecutablePath)

    return Get-CimInstance Win32_Process -Filter "Name = '$processName'" |
        Where-Object {
            $_.ExecutablePath -and
            [System.IO.Path]::GetFullPath($_.ExecutablePath) -ieq $expectedPath -and
            $_.CommandLine -like "*$RequiredCommandLine*"
        } |
        Select-Object -First 1
}

$phpProcess = $null

if (Test-Path $phpPidFile)
{
    $savedPhpPid = (Get-Content -Raw -Path $phpPidFile).Trim()

    if ($savedPhpPid -match '^\d+$')
    {
        $phpProcess = Get-OwnedProcess -ExecutablePath $phpCgi -RequiredCommandLine "-b 127.0.0.1:9000" |
            Where-Object { $_.ProcessId -eq [int]$savedPhpPid } |
            Select-Object -First 1
    }
}

if ($null -eq $phpProcess)
{
    $phpProcess = Get-OwnedProcess -ExecutablePath $phpCgi -RequiredCommandLine "-b 127.0.0.1:9000" |
        Select-Object -First 1
}

if ($null -eq $phpProcess)
{
    $env:PHPRC = Join-Path $phpRoot "php.ini"
    Remove-Item $phpStdout, $phpStderr -Force -ErrorAction SilentlyContinue

    $startedPhp = Start-Process -FilePath $phpCgi -ArgumentList @("-b", "127.0.0.1:9000") -WorkingDirectory $phpRoot -WindowStyle Hidden -RedirectStandardOutput $phpStdout -RedirectStandardError $phpStderr -PassThru

    Start-Sleep -Seconds 2

    $phpProcess = Get-OwnedProcess -ExecutablePath $phpCgi -RequiredCommandLine "-b 127.0.0.1:9000" |
        Select-Object -First 1

    if ($null -eq $phpProcess)
    {
        throw "PHP FastCGI gagal berjalan. Periksa $phpStderr dan $phpStdout. Proses awal PID $($startedPhp.Id)."
    }

    Set-Content -Path $phpPidFile -Value $phpProcess.ProcessId -Encoding ASCII
}
else
{
    Set-Content -Path $phpPidFile -Value $phpProcess.ProcessId -Encoding ASCII
    Write-Host "PHP FastCGI Aminmart Connector sudah berjalan (PID $($phpProcess.ProcessId))."
}

$apacheProcess = $null

if (Test-Path $apachePidFile)
{
    $savedApachePid = (Get-Content -Raw -Path $apachePidFile).Trim()

    if ($savedApachePid -match '^\d+$')
    {
        $apacheProcess = Get-OwnedProcess -ExecutablePath $httpd -RequiredCommandLine $apacheConfig |
            Where-Object { $_.ProcessId -eq [int]$savedApachePid } |
            Select-Object -First 1
    }
}

if ($null -eq $apacheProcess)
{
    $apacheProcess = Get-OwnedProcess -ExecutablePath $httpd -RequiredCommandLine $apacheConfig |
        Select-Object -First 1
}

if ($null -eq $apacheProcess)
{
    Remove-Item $apacheStdout, $apacheStderr -Force -ErrorAction SilentlyContinue

    $apacheArguments = '-d "' + $apacheRoot + '" -f "' + $apacheConfig + '"'
    $startedApache = Start-Process -FilePath $httpd -ArgumentList $apacheArguments -WorkingDirectory $apacheRoot -WindowStyle Hidden -RedirectStandardOutput $apacheStdout -RedirectStandardError $apacheStderr -PassThru

    Start-Sleep -Seconds 2

    if (-not (Test-Path $apachePidFile))
    {
        throw "Apache tidak membuat PID file. Periksa $logsRoot\apache-error.log, $apacheStderr, dan $apacheStdout. Proses awal PID $($startedApache.Id)."
    }

    $apachePid = (Get-Content -Raw -Path $apachePidFile).Trim()

    if ($apachePid -notmatch '^\d+$')
    {
        throw "PID file Apache tidak valid: $apachePidFile"
    }

    $apacheProcess = Get-OwnedProcess -ExecutablePath $httpd -RequiredCommandLine $apacheConfig |
        Where-Object { $_.ProcessId -eq [int]$apachePid } |
        Select-Object -First 1

    if ($null -eq $apacheProcess)
    {
        throw "Apache PID file ditemukan tetapi proses Apache milik Aminmart Connector tidak aktif. Periksa log Apache."
    }
}
else
{
    Write-Host "Apache Aminmart Connector sudah berjalan (PID $($apacheProcess.ProcessId))."
}

Write-Host ""
Write-Host "Aminmart Connector berhasil dimulai."
Write-Host "HTTP listener : http://SERVER-LAN-IP:4514"
Write-Host "PHP FastCGI   : 127.0.0.1:9000 (PID $($phpProcess.ProcessId))"
Write-Host "Apache PID    : $($apacheProcess.ProcessId)"
Write-Host "Logs          : $logsRoot"
