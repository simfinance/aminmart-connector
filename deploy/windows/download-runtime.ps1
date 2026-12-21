param(
    [string]$PackageRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
)

$ErrorActionPreference = "Stop"

$root = [System.IO.Path]::GetFullPath($PackageRoot)
$runtimeRoot = Join-Path $root "runtime"
$apacheRoot = Join-Path $runtimeRoot "apache"
$phpRoot = Join-Path $runtimeRoot "php"
$downloadRoot = Join-Path $runtimeRoot "downloads"
$tempRoot = Join-Path $runtimeRoot "temp"

$apacheUrl = "https://www.apachelounge.com/download/VS18/binaries/httpd-2.4.72-261209-Win64-VS18.zip"
$apacheFile = Join-Path $downloadRoot "apache-2.4.72-win64-vs18.zip"
$apacheSha256 = "12940BA85884332B3CBF6C0E3B03DD74819087DF6BC42032B4105B7D847C61A2"

$phpUrl = "https://downloads.php.net/~windows/releases/archives/php-8.3.38-nts-Win32-vs16-x64.zip"
$phpFile = Join-Path $downloadRoot "php-8.3.38-nts-win32-vs16-x64.zip"
$phpSha256 = "609140C75D5A7AF995AB350BE3F5A0013940B9C36BFB5D7396CE11C94A50CA03"

New-Item -ItemType Directory -Force -Path $downloadRoot | Out-Null
New-Item -ItemType Directory -Force -Path $tempRoot | Out-Null

function Get-VerifiedArchive
{
    param(
        [string]$Url,
        [string]$Destination,
        [string]$ExpectedSha256
    )

    if (-not (Test-Path -LiteralPath $Destination))
    {
        Write-Host "Mengunduh $([System.IO.Path]::GetFileName($Destination))..."

        $curlCommand = Get-Command "curl.exe" -ErrorAction SilentlyContinue

        if ($null -ne $curlCommand)
        {
            & $curlCommand.Source --fail --location --retry 3 --retry-delay 2 --output $Destination $Url

            if ($LASTEXITCODE -ne 0)
            {
                Remove-Item -LiteralPath $Destination -Force -ErrorAction SilentlyContinue
                throw "Unduhan gagal untuk $Url. Kode curl: $LASTEXITCODE"
            }
        }
        else
        {
            try
            {
                Invoke-WebRequest -Uri $Url -OutFile $Destination -MaximumRedirection 10 -UseBasicParsing
            }
            catch
            {
                Remove-Item -LiteralPath $Destination -Force -ErrorAction SilentlyContinue
                throw "Unduhan gagal untuk $Url. Detail: $($_.Exception.Message)"
            }
        }
    }

    $actualHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash

    if ($actualHash -ne $ExpectedSha256)
    {
        Remove-Item -LiteralPath $Destination -Force
        throw "Checksum SHA-256 tidak cocok untuk $Destination. Arsip dihapus demi keamanan."
    }
}

Get-VerifiedArchive -Url $apacheUrl -Destination $apacheFile -ExpectedSha256 $apacheSha256
Get-VerifiedArchive -Url $phpUrl -Destination $phpFile -ExpectedSha256 $phpSha256

$apacheExtract = Join-Path $tempRoot "apache"
$phpExtract = Join-Path $tempRoot "php"

Remove-Item $apacheExtract, $phpExtract -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $apacheExtract, $phpExtract | Out-Null

Expand-Archive -LiteralPath $apacheFile -DestinationPath $apacheExtract -Force
Expand-Archive -LiteralPath $phpFile -DestinationPath $phpExtract -Force

$apacheSource = Join-Path $apacheExtract "Apache24"

if (-not (Test-Path -LiteralPath (Join-Path $apacheSource "bin\httpd.exe")))
{
    $apacheCandidate = Get-ChildItem -LiteralPath $apacheExtract -Directory | Where-Object {
        Test-Path -LiteralPath (Join-Path $_.FullName "bin\httpd.exe")
    } | Select-Object -First 1

    if ($null -eq $apacheCandidate)
    {
        throw "Struktur paket Apache tidak dikenali."
    }

    $apacheSource = $apacheCandidate.FullName
}

if (-not (Test-Path -LiteralPath (Join-Path $phpExtract "php-cgi.exe")))
{
    throw "Paket PHP tidak berisi php-cgi.exe."
}

New-Item -ItemType Directory -Force -Path $apacheRoot, $phpRoot | Out-Null

Copy-Item -Path (Join-Path $apacheSource "*") -Destination $apacheRoot -Recurse -Force
Copy-Item -Path (Join-Path $phpExtract "*") -Destination $phpRoot -Recurse -Force

$phpProductionIni = Join-Path $phpRoot "php.ini-production"
$phpIni = Join-Path $phpRoot "php.ini"

if (-not (Test-Path -LiteralPath $phpProductionIni))
{
    throw "php.ini-production tidak ditemukan pada paket PHP."
}

Copy-Item -LiteralPath $phpProductionIni -Destination $phpIni -Force

$iniContent = Get-Content -Raw -LiteralPath $phpIni
$normalizedPhpRoot = $phpRoot.Replace("\", "/")
$iniContent = $iniContent -replace '(?m)^;?\s*extension_dir\s*=.*$', ('extension_dir = "' + $normalizedPhpRoot + '/ext"')

$iniContent += @"

; Ekstensi yang diperlukan Aminmart Connector dan Laravel.
extension=curl
extension=dom
extension=fileinfo
extension=mbstring
extension=openssl
extension=pdo_sqlite
extension=simplexml
extension=sqlite3
extension=xml
extension=xmlreader
extension=xmlwriter
extension=zip
"@

Set-Content -LiteralPath $phpIni -Value $iniContent -Encoding ASCII

$requiredPhpExtensions = @(
    "php_curl.dll",
    "php_dom.dll",
    "php_fileinfo.dll",
    "php_mbstring.dll",
    "php_openssl.dll",
    "php_pdo_sqlite.dll",
    "php_simplexml.dll",
    "php_sqlite3.dll",
    "php_xml.dll",
    "php_xmlreader.dll",
    "php_xmlwriter.dll",
    "php_zip.dll"
)

foreach ($extension in $requiredPhpExtensions)
{
    $extensionPath = Join-Path $phpRoot "ext\$extension"

    if (-not (Test-Path -LiteralPath $extensionPath))
    {
        throw "Ekstensi PHP wajib tidak ditemukan: $extensionPath"
    }
}

$requiredApacheModules = @(
    "mod_mpm_winnt.so",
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
        throw "Modul Apache wajib tidak ditemukan: $modulePath"
    }
}

$requiredPhpExtensions = @(
    "php_curl.dll",
    "php_dom.dll",
    "php_fileinfo.dll",
    "php_mbstring.dll",
    "php_openssl.dll",
    "php_pdo_sqlite.dll",
    "php_simplexml.dll",
    "php_sqlite3.dll",
    "php_xml.dll",
    "php_xmlreader.dll",
    "php_xmlwriter.dll",
    "php_zip.dll"
)

foreach ($extension in $requiredPhpExtensions)
{
    $extensionPath = Join-Path $phpRoot "ext\\$extension"

    if (-not (Test-Path -LiteralPath $extensionPath))
    {
        throw "Ekstensi PHP wajib tidak ditemukan: $extensionPath"
    }
}

$requiredApacheModules = @(
    "mod_mpm_winnt.so",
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
    $modulePath = Join-Path $apacheRoot "modules\\$module"

    if (-not (Test-Path -LiteralPath $modulePath))
    {
        throw "Modul Apache wajib tidak ditemukan: $modulePath"
    }
}

Remove-Item $apacheExtract, $phpExtract -Recurse -Force

Write-Host ""
Write-Host "Runtime berhasil dipasang:"
Write-Host "Apache: Apache Lounge 2.4.72 x64 VS18"
Write-Host "PHP: PHP 8.3.38 x64 NTS"
Write-Host "Lokasi: $runtimeRoot"
Write-Host "PHP extension_dir: $phpRoot\ext"
Write-Host "PHP extension_dir: $phpRoot\\ext"
Write-Host ""
Write-Host "Pastikan Microsoft Visual C++ Redistributable x64 yang sesuai sudah tersedia."
, ('extension_dir = "' + $normalizedPhpRoot + '/ext"')

$iniContent += @"

; Ekstensi yang diperlukan Aminmart Connector dan Laravel.
extension=curl
extension=dom
extension=fileinfo
extension=mbstring
extension=openssl
extension=pdo_sqlite
extension=simplexml
extension=sqlite3
extension=xml
extension=xmlreader
extension=xmlwriter
extension=zip
"@

Set-Content -LiteralPath $phpIni -Value $iniContent -Encoding ASCII

Remove-Item $apacheExtract, $phpExtract -Recurse -Force

Write-Host ""
Write-Host "Runtime berhasil dipasang:"
Write-Host "Apache: Apache Lounge 2.4.72 x64 VS18"
Write-Host "PHP: PHP 8.3.38 x64 NTS"
Write-Host "Lokasi: $runtimeRoot"
Write-Host ""
Write-Host "Pastikan Microsoft Visual C++ Redistributable x64 yang sesuai sudah tersedia."
