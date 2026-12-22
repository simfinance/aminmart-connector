param(
    [string]$PackageRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
)

$ErrorActionPreference = "Stop"

$root = [System.IO.Path]::GetFullPath($PackageRoot)
$apacheRoot = [System.IO.Path]::GetFullPath((Join-Path $root "runtime\apache"))
$appRoot = $root
$logsRoot = Join-Path $root "logs"
$templatePath = Join-Path $PSScriptRoot "apache\httpd.conf.template"
$configPath = Join-Path $apacheRoot "conf\httpd.conf"
$httpd = Join-Path $apacheRoot "bin\httpd.exe"

if (-not (Test-Path (Join-Path $appRoot "public\index.php")))
{
    throw "Folder instalasi belum berisi project Laravel Aminmart Connector."
}

if (-not (Test-Path (Join-Path $appRoot "vendor\autoload.php")))
{
    throw "Folder vendor belum tersedia. Jalankan composer install terlebih dahulu."
}

if (-not (Test-Path $templatePath))
{
    throw "Template konfigurasi Apache tidak ditemukan: $templatePath"
}

if (-not (Test-Path $httpd))
{
    throw "Apache belum terpasang. Jalankan download-runtime.bat terlebih dahulu."
}

$requiredApacheModules = @(
    "mod_authz_core.so",
    "mod_authz_host.so",
    "mod_dir.so",
    "mod_mime.so",
    "mod_log_config.so",
    "mod_rewrite.so",
    "mod_proxy.so",
    "mod_proxy_fcgi.so",
    "mod_headers.so",
    "mod_env.so",
    "mod_setenvif.so"
)

foreach ($module in $requiredApacheModules)
{
    $modulePath = Join-Path $apacheRoot "modules\$module"

    if (-not (Test-Path -LiteralPath $modulePath))
    {
        throw "Modul Apache tidak ditemukan: $modulePath. Runtime Apache perlu diunduh ulang."
    }
}

New-Item -ItemType Directory -Force -Path $logsRoot | Out-Null
New-Item -ItemType Directory -Force -Path (Split-Path $configPath -Parent) | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $apacheRoot "logs") | Out-Null

$normalizedRoot = $root.Replace("\", "/")
$normalizedApp = $appRoot.Replace("\", "/")
$normalizedApache = $apacheRoot.Replace("\", "/")
$normalizedLogs = ([System.IO.Path]::GetFullPath($logsRoot)).Replace("\", "/")

$template = Get-Content -Raw -Path $templatePath
$replacements = @{
    "@AMINMART_ROOT@" = $normalizedRoot
    "@AMINMART_APP@" = $normalizedApp
    "@AMINMART_APACHE@" = $normalizedApache
    "@AMINMART_LOGS@" = $normalizedLogs
}

foreach ($key in $replacements.Keys)
{
    $template = $template.Replace($key, $replacements[$key])
}

if ($template -match "@AMINMART_(ROOT|APP|APACHE|LOGS)@")
{
    throw "Masih ada placeholder path yang belum tergantikan pada konfigurasi Apache."
}

Set-Content -Path $configPath -Value $template -Encoding ASCII

if (-not (Test-Path $apacheRoot -PathType Container))
{
    throw "ServerRoot Apache tidak ditemukan: $apacheRoot"
}

$diagnosticPath = Join-Path $logsRoot "apache-config-test.log"
$previousErrorActionPreference = $ErrorActionPreference
$apacheOutput = @()
$apacheExitCode = -1

try
{
    # Apache may write useful diagnostics to stderr on Windows.
    # Capture both streams and preserve the native process exit code.
    $ErrorActionPreference = "Continue"
    $apacheOutput = @(& $httpd -d $apacheRoot -f $configPath -t 2>&1)
    $apacheExitCode = $LASTEXITCODE
}
catch
{
    $apacheOutput += $_.Exception.Message
}
finally
{
    $ErrorActionPreference = $previousErrorActionPreference
}

$diagnosticLines = @(
    "Tanggal: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
    "Apache: $httpd"
    "Config: $configPath"
    "Exit code: $apacheExitCode"
    ""
)

$diagnosticLines += @($apacheOutput | ForEach-Object { [string]$_ })
Set-Content -LiteralPath $diagnosticPath -Value $diagnosticLines -Encoding UTF8

Write-Host ""
Write-Host "Hasil pemeriksaan Apache:"
if ($apacheOutput.Count -gt 0)
{
    $apacheOutput | ForEach-Object { Write-Host ([string]$_) }
}
else
{
    Write-Host "Apache tidak menghasilkan pesan diagnostik."
}

if ($apacheExitCode -ne 0)
{
    Write-Host ""
    Write-Host "Log diagnostik tersimpan di: $diagnosticPath"
    throw "Validasi Apache gagal dengan exit code $apacheExitCode. Log lengkap: $diagnosticPath"
}

Write-Host ""
Write-Host "Konfigurasi Apache berhasil dibuat dan divalidasi."
Write-Host "ServerRoot : $apacheRoot"
Write-Host "Config     : $configPath"
Write-Host "Listener   : 0.0.0.0:4514"
