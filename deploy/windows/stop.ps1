param(
    [string]$PackageRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
)

$ErrorActionPreference = "Stop"

$root = [System.IO.Path]::GetFullPath($PackageRoot)
$apacheRoot = Join-Path $root "runtime\apache"
$apacheConfig = Join-Path $apacheRoot "conf\httpd.conf"
$httpd = Join-Path $apacheRoot "bin\httpd.exe"
$phpCgi = Join-Path $root "runtime\php\php-cgi.exe"
$phpPidFile = Join-Path $root "runtime\state\php-cgi.pid"

function Get-OwnedPhpProcesses
{
    if (-not (Test-Path -LiteralPath $phpCgi))
    {
        return @()
    }

    $expectedPhp = [System.IO.Path]::GetFullPath($phpCgi)

    return @(
        Get-CimInstance Win32_Process -Filter "Name = 'php-cgi.exe'" -ErrorAction SilentlyContinue |
            Where-Object {
                $_.ExecutablePath -and
                [System.IO.Path]::GetFullPath($_.ExecutablePath) -ieq $expectedPhp -and
                $_.CommandLine -like "*-b 127.0.0.1:9000*"
            }
    )
}

function Get-OwnedApacheProcesses
{
    if (-not (Test-Path -LiteralPath $httpd))
    {
        return @()
    }

    $expectedHttpd = [System.IO.Path]::GetFullPath($httpd)

    return @(
        Get-CimInstance Win32_Process -Filter "Name = 'httpd.exe'" -ErrorAction SilentlyContinue |
            Where-Object {
                $_.ExecutablePath -and
                [System.IO.Path]::GetFullPath($_.ExecutablePath) -ieq $expectedHttpd -and
                $_.CommandLine -like "*$apacheConfig*"
            }
    )
}

# Apache is launched as an application-owned process, not as a Windows service.
# Stop only processes whose executable and command line match this installation.
$apacheProcesses = @(Get-OwnedApacheProcesses)

foreach ($process in $apacheProcesses)
{
    Stop-Process -Id $process.ProcessId -Force -ErrorAction SilentlyContinue
}

Start-Sleep -Seconds 2

$phpProcesses = @(Get-OwnedPhpProcesses)

foreach ($process in $phpProcesses)
{
    Stop-Process -Id $process.ProcessId -Force -ErrorAction SilentlyContinue
}

$deadline = (Get-Date).AddSeconds(15)

do
{
    Start-Sleep -Milliseconds 500
    $remainingApache = @(Get-OwnedApacheProcesses)
    $remainingPhp = @(Get-OwnedPhpProcesses)
}
while (($remainingApache.Count -gt 0 -or $remainingPhp.Count -gt 0) -and (Get-Date) -lt $deadline)

if ($remainingApache.Count -gt 0)
{
    $remainingIds = ($remainingApache | ForEach-Object { $_.ProcessId }) -join ", "
    throw "Apache Aminmart Connector masih berjalan (PID: $remainingIds). Folder tidak boleh diganti."
}

if ($remainingPhp.Count -gt 0)
{
    $remainingIds = ($remainingPhp | ForEach-Object { $_.ProcessId }) -join ", "
    throw "PHP Aminmart Connector masih berjalan (PID: $remainingIds). Folder tidak boleh diganti."
}

if (Test-Path -LiteralPath $phpPidFile)
{
    Remove-Item -LiteralPath $phpPidFile -Force -ErrorAction SilentlyContinue
}

Write-Host "PHP FastCGI milik Aminmart Connector sudah berhenti."
Write-Host "Proses PHP XAMPP/POS tidak ditargetkan."
Write-Host "Perintah stop Aminmart Connector selesai."
