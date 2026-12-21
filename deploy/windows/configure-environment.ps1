param(
    [Parameter(Mandatory = $true)]
    [string]$SourcePath,

    [Parameter(Mandatory = $true)]
    [string]$ProjectRoot
)

$ErrorActionPreference = "Stop"

$project = [System.IO.Path]::GetFullPath($ProjectRoot)
$source = (Resolve-Path -LiteralPath $SourcePath -ErrorAction Stop).Path
$sourceFrm = Join-Path $source "djual.frm"
$envFile = Join-Path $project ".env"

if (-not (Test-Path -LiteralPath $sourceFrm -PathType Leaf))
{
    throw "File djual.frm tidak ditemukan pada folder sumber: $source"
}

if (-not (Test-Path -LiteralPath $envFile -PathType Leaf))
{
    throw "File .env tidak ditemukan: $envFile"
}

$route = Get-NetRoute -DestinationPrefix "0.0.0.0/0" -ErrorAction SilentlyContinue |
    Sort-Object RouteMetric |
    Select-Object -First 1

$ip = $null

if ($null -ne $route)
{
    $ip = Get-NetIPAddress -InterfaceIndex $route.InterfaceIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue |
        Where-Object {
            $_.IPAddress -notlike "169.254.*" -and
            $_.IPAddress -ne "127.0.0.1"
        } |
        Select-Object -First 1 -ExpandProperty IPAddress
}

if ([string]::IsNullOrWhiteSpace($ip))
{
    throw "IPv4 LAN server tidak ditemukan. Periksa konfigurasi jaringan Windows."
}

$lines = [System.Collections.Generic.List[string]]::new()
Get-Content -LiteralPath $envFile | ForEach-Object {
    $lines.Add($_)
}

function Set-EnvironmentValue
{
    param(
        [string]$Name,
        [string]$Value
    )

    $pattern = "^\s*" + [regex]::Escape($Name) + "\s*=.*$"
    $replacement = $Name + "=" + $Value
    $found = $false

    for ($i = 0; $i -lt $lines.Count; $i++)
    {
        if ($lines[$i] -match $pattern)
        {
            if (-not $found)
            {
                $lines[$i] = $replacement
                $found = $true
            }
            else
            {
                $lines[$i] = $null
            }
        }
    }

    for ($i = $lines.Count - 1; $i -ge 0; $i--)
    {
        if ($null -eq $lines[$i])
        {
            $lines.RemoveAt($i)
        }
    }

    if (-not $found)
    {
        $lines.Add($replacement)
    }
}

$sourceValue = $source.Replace("\", "/")
$indexPath = Join-Path $project "storage\app\aminmart\indexes"
$indexValue = [System.IO.Path]::GetFullPath($indexPath).Replace("\", "/")

Set-EnvironmentValue -Name "APP_ENV" -Value "production"
Set-EnvironmentValue -Name "APP_DEBUG" -Value "false"
Set-EnvironmentValue -Name "APP_URL" -Value ("http://" + $ip + ":4514")
Set-EnvironmentValue -Name "SESSION_DRIVER" -Value "file"
Set-EnvironmentValue -Name "CACHE_STORE" -Value "file"
Set-EnvironmentValue -Name "QUEUE_CONNECTION" -Value "sync"
Set-EnvironmentValue -Name "AMINMART_DATABASE_PATH" -Value ('"' + $sourceValue + '"')
Set-EnvironmentValue -Name "AMINMART_INDEX_PATH" -Value ('"' + $indexValue + '"')

$utf8WithoutBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllLines($envFile, $lines, $utf8WithoutBom)

Write-Host "Konfigurasi Laravel berhasil disiapkan."
Write-Host "IPv4 server : $ip"
Write-Host "Sumber POS  : $source"
Write-Host "Index       : $indexValue"
