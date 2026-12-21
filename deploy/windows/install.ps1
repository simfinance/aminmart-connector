param(
    [string]$PackageRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\\..")).Path
)

$ErrorActionPreference = "Stop"

$root = [System.IO.Path]::GetFullPath($PackageRoot)
$apacheRoot = Join-Path $root "runtime\\apache"
$appRoot = Join-Path $root "application"
$logsRoot = Join-Path $root "logs"
$templatePath = Join-Path $PSScriptRoot "apache\\httpd.conf.template"
$configPath = Join-Path $apacheRoot "conf\\httpd.conf"

if (-not (Test-Path (Join-Path $appRoot "public\\index.php")))
{
    throw "Folder application belum berisi project Laravel Aminmart Connector."
}

if (-not (Test-Path (Join-Path $appRoot "vendor\\autoload.php")))
{
    throw "Folder vendor belum tersedia. Siapkan dependency Laravel terlebih dahulu."
}

New-Item -ItemType Directory -Force -Path $logsRoot | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $apacheRoot "logs") | Out-Null

$template = Get-Content -Raw -Path $templatePath
$replacements = @{
    "@AMINMART_ROOT@" = $root.Replace("\\", "/")
    "@AMINMART_APP@" = $appRoot.Replace("\\", "/")
    "@AMINMART_APACHE@" = $apacheRoot.Replace("\\", "/")
    "@AMINMART_LOGS@" = $logsRoot.Replace("\\", "/")
}

foreach ($key in $replacements.Keys)
{
    $template = $template.Replace($key, $replacements[$key])
}

Set-Content -Path $configPath -Value $template -Encoding ASCII

$httpd = Join-Path $apacheRoot "bin\\httpd.exe"

if (-not (Test-Path $httpd))
{
    throw "Apache belum terpasang. Jalankan download-runtime.bat terlebih dahulu."
}

& $httpd -t -f $configPath -d $apacheRoot

if ($LASTEXITCODE -ne 0)
{
    throw "Validasi konfigurasi Apache gagal. Periksa modul dan file konfigurasi runtime."
}

Write-Host "Konfigurasi Apache berhasil dibuat dan divalidasi: $configPath"
Write-Host "Fixed listener: 0.0.0.0:4514"
