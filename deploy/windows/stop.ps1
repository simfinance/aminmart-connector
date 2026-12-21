param(
    [string]$PackageRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
)

$ErrorActionPreference = "Continue"

$root = [System.IO.Path]::GetFullPath($PackageRoot)
$apacheRoot = Join-Path $root "runtime\apache"
$apacheConfig = Join-Path $apacheRoot "conf\httpd.conf"
$httpd = Join-Path $apacheRoot "bin\httpd.exe"
$phpCgi = Join-Path $root "runtime\php\php-cgi.exe"
$phpPidFile = Join-Path $root "runtime\state\php-cgi.pid"

if ((Test-Path $httpd) -and (Test-Path $apacheConfig))
{
    $apacheArguments = '-d "' + $apacheRoot + '" -f "' + $apacheConfig + '" -k stop'
    Start-Process -FilePath $httpd -ArgumentList $apacheArguments -WorkingDirectory $apacheRoot -Wait -NoNewWindow
}

if (Test-Path $phpPidFile)
{
    $phpPid = (Get-Content -Raw -Path $phpPidFile).Trim()

    if ($phpPid -match '^\d+$' -and (Test-Path $phpCgi))
    {
        $expectedPhp = [System.IO.Path]::GetFullPath($phpCgi)
        $phpProcess = Get-CimInstance Win32_Process -Filter "ProcessId = $([int]$phpPid)" -ErrorAction SilentlyContinue

        if (
            $null -ne $phpProcess -and
            $phpProcess.ExecutablePath -and
            [System.IO.Path]::GetFullPath($phpProcess.ExecutablePath) -ieq $expectedPhp -and
            $phpProcess.CommandLine -like "*-b 127.0.0.1:9000*"
        )
        {
            Stop-Process -Id ([int]$phpPid) -Force -ErrorAction SilentlyContinue
            Write-Host "PHP FastCGI Aminmart Connector dihentikan (PID $phpPid)."
        }
        else
        {
            Write-Host "PID file PHP tidak menunjuk ke proses Aminmart Connector. Proses tidak disentuh."
        }
    }

    Remove-Item $phpPidFile -Force -ErrorAction SilentlyContinue
}

Write-Host "Perintah stop Aminmart Connector selesai. Proses XAMPP/POS tidak ditargetkan."
