param(
    [Parameter(Mandatory = $true)]
    [string]$TargetPath,

    [switch]$RemoveBackups
)

$ErrorActionPreference = "Stop"

$target = [System.IO.Path]::GetFullPath($TargetPath).TrimEnd("\")
$leaf = Split-Path -Leaf $target
$parent = Split-Path -Parent $target

if ([string]::IsNullOrWhiteSpace($leaf) -or [string]::IsNullOrWhiteSpace($parent))
{
    throw "Folder instalasi tidak valid."
}

if ($leaf -notmatch "^AminmartConnector")
{
    throw "Pembersihan dibatalkan. Nama folder tidak dikenali sebagai folder Aminmart Connector."
}

$targets = @()

if (Test-Path -LiteralPath $target)
{
    $targets += Get-Item -LiteralPath $target -Force
}

if ($RemoveBackups -and (Test-Path -LiteralPath $parent))
{
    $backupPattern = [regex]::Escape($leaf) + "\.backup-[0-9]{8}-[0-9]{6}$"

    $targets += @(
        Get-ChildItem -LiteralPath $parent -Directory -Force |
            Where-Object { $_.Name -match $backupPattern }
    )
}

if ($targets.Count -eq 0)
{
    Write-Host "Tidak ada folder instalasi atau backup yang perlu dibersihkan."
    exit 0
}

Write-Host ""
Write-Host "Folder berikut akan dihapus:"
foreach ($item in $targets)
{
    Write-Host " - $($item.FullName)"
}

Write-Host ""
Write-Host "PERINGATAN: .env, runtime Apache/PHP, log, cache, dan seluruh file"
Write-Host "di dalam folder tersebut akan dihapus. Data POS di luar folder ini"
Write-Host "tidak disentuh."
Write-Host ""

$confirmation = Read-Host "Ketik HAPUS untuk melanjutkan"

if ($confirmation -cne "HAPUS")
{
    Write-Host "Pembersihan dibatalkan. Tidak ada folder yang dihapus."
    exit 0
}

foreach ($item in $targets)
{
    $stopScript = Join-Path $item.FullName "deploy\windows\stop.ps1"

    if (Test-Path -LiteralPath $stopScript)
    {
        Write-Host "Menghentikan proses milik instalasi: $($item.FullName)"
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $stopScript -PackageRoot $item.FullName

        if ($LASTEXITCODE -ne 0)
        {
            throw "Proses Aminmart Connector belum berhasil dihentikan. Folder tidak dihapus: $($item.FullName)"
        }
    }

    $removed = $false
    $lastError = $null

    for ($attempt = 1; $attempt -le 8; $attempt++)
    {
        try
        {
            [GC]::Collect()
            [GC]::WaitForPendingFinalizers()

            Remove-Item -LiteralPath $item.FullName -Recurse -Force -ErrorAction Stop
            $removed = $true
            break
        }
        catch
        {
            $lastError = $_
            Write-Warning "Folder masih terkunci (percobaan $attempt dari 8): $($item.FullName)"
            Start-Sleep -Seconds 3
        }
    }

    if (-not $removed)
    {
        throw "Folder belum dapat dihapus karena masih digunakan proses lain: $($item.FullName). Tutup Explorer/terminal yang membuka folder tersebut dan coba lagi. Detail: $($lastError.Exception.Message)"
    }

    Write-Host "Berhasil dihapus: $($item.FullName)"
}

Write-Host ""
Write-Host "Pembersihan Aminmart Connector selesai."
Write-Host "XAMPP, MySQL, dan layanan POS di luar folder instalasi tidak disentuh."
