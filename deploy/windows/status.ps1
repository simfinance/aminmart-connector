param(
    [string]$PackageRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
)

$root = [System.IO.Path]::GetFullPath($PackageRoot)
$phpCgi = Join-Path $root "runtime\php\php-cgi.exe"
$httpd = Join-Path $root "runtime\apache\bin\httpd.exe"
$apacheConfig = Join-Path $root "runtime\apache\conf\httpd.conf"

function Find-OwnedProcess
{
    param(
        [string]$ExecutablePath,
        [string]$RequiredCommandLine
    )

    if (-not (Test-Path $ExecutablePath))
    {
        return $null
    }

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

Write-Host "Aminmart Connector runtime status"
Write-Host ""

$phpProcess = Find-OwnedProcess -ExecutablePath $phpCgi -RequiredCommandLine "-b 127.0.0.1:9000"

if ($null -ne $phpProcess)
{
    Write-Host "PHP FastCGI : RUNNING (PID $($phpProcess.ProcessId))"
}
else
{
    Write-Host "PHP FastCGI : STOPPED"
}

$apacheProcess = Find-OwnedProcess -ExecutablePath $httpd -RequiredCommandLine "-f $apacheConfig"

if ($null -ne $apacheProcess)
{
    Write-Host "Apache      : RUNNING (PID $($apacheProcess.ProcessId))"
}
else
{
    Write-Host "Apache      : STOPPED"
}

Write-Host "HTTP port   : 4514 (fixed configuration)"
