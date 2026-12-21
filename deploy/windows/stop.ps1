param(
    [string]$PackageRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\\..")).Path
)

$ErrorActionPreference = "Continue"

$root = [System.IO.Path]::GetFullPath($PackageRoot)
$apacheRoot = Join-Path $root "runtime\\apache"
$apacheConfig = Join-Path $apacheRoot "conf\\httpd.conf"
$httpd = Join-Path $apacheRoot "bin\\httpd.exe"
$stateRoot = Join-Path $root "runtime\\state"
$phpPidFile = Join-Path $stateRoot "php-cgi.pid"

if ((Test-Path $httpd) -and (Test-Path $apacheConfig))
{
    Start-Process -FilePath $httpd -ArgumentList @("-f", $apacheConfig, "-d", $apacheRoot, "-k", "stop") -WorkingDirectory $apacheRoot -Wait -NoNewWindow
}

if (Test-Path $phpPidFile)
{
    $phpPid = Get-Content -Raw -Path $phpPidFile

    if ($phpPid -match "^\\d+$")
    {
        Stop-Process -Id ([int]$phpPid) -Force -ErrorAction SilentlyContinue
    }

    Remove-Item $phpPidFile -Force -ErrorAction SilentlyContinue
}

Write-Host "Aminmart Connector stop command completed."
