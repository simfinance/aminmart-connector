param(
    [string]$PackageRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\\..")).Path
)

$root = [System.IO.Path]::GetFullPath($PackageRoot)
$stateRoot = Join-Path $root "runtime\\state"
$phpPidFile = Join-Path $stateRoot "php-cgi.pid"

Write-Host "Aminmart Connector runtime status"

if (Test-Path $phpPidFile)
{
    $phpPid = Get-Content -Raw -Path $phpPidFile
    $phpProcess = Get-Process -Id ([int]$phpPid) -ErrorAction SilentlyContinue

    if ($null -ne $phpProcess)
    {
        Write-Host "PHP FastCGI: RUNNING (PID $phpPid)"
    }
    else
    {
        Write-Host "PHP FastCGI: STOPPED"
    }
}
else
{
    Write-Host "PHP FastCGI: STOPPED"
}

Write-Host "Apache listener configured at TCP 4514."
