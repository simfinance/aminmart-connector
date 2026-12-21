param(
    [string]$PackageRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\\..")).Path
)

$ErrorActionPreference = "Stop"

$root = [System.IO.Path]::GetFullPath($PackageRoot)
$phpRoot = Join-Path $root "runtime\\php"
$apacheRoot = Join-Path $root "runtime\\apache"
$phpCgi = Join-Path $phpRoot "php-cgi.exe"
$httpd = Join-Path $apacheRoot "bin\\httpd.exe"
$apacheConfig = Join-Path $apacheRoot "conf\\httpd.conf"
$logsRoot = Join-Path $root "logs"
$stateRoot = Join-Path $root "runtime\\state"

New-Item -ItemType Directory -Force -Path $logsRoot | Out-Null
New-Item -ItemType Directory -Force -Path $stateRoot | Out-Null

if (-not (Test-Path $phpCgi))
{
    throw "PHP FastCGI executable not found: $phpCgi"
}

if (-not (Test-Path $httpd))
{
    throw "Apache executable not found: $httpd"
}

if (-not (Test-Path $apacheConfig))
{
    throw "Apache configuration not found. Run install.bat first."
}

$env:PHPRC = Join-Path $phpRoot "php.ini"
$phpProcess = Start-Process -FilePath $phpCgi -ArgumentList @("-b", "127.0.0.1:9000") -WorkingDirectory $phpRoot -WindowStyle Hidden -PassThru
Set-Content -Path (Join-Path $stateRoot "php-cgi.pid") -Value $phpProcess.Id

Start-Sleep -Milliseconds 700

Start-Process -FilePath $httpd -ArgumentList @("-f", $apacheConfig, "-d", $apacheRoot, "-k", "start") -WorkingDirectory $apacheRoot -WindowStyle Hidden

Write-Host "Aminmart Connector startup command submitted."
Write-Host "HTTP listener: http://SERVER-LAN-IP:4514"
Write-Host "PHP FastCGI PID: $($phpProcess.Id)"
Write-Host "Logs: $logsRoot"
