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

Write-Host "Apache configuration generated: $configPath"
Write-Host "Fixed listener: 0.0.0.0:4514"
