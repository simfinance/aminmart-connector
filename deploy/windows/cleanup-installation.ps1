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

function Stop-ProcessesOwnedByInstallation
{
    param(
        [Parameter(Mandatory = $true)]
        [string]$InstallationPath
    )

    $normalizedPath = [System.IO.Path]::GetFullPath($InstallationPath).TrimEnd("\") + "\"
    $currentProcessId = $PID

    $processes = @(
        Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
            Where-Object {
                $_.ProcessId -ne $currentProcessId -and
                (
                    ($_.ExecutablePath -and $_.ExecutablePath.StartsWith(
                        $normalizedPath,
                        [System.StringComparison]::OrdinalIgnoreCase
                    )) -or
                    ($_.CommandLine -and $_.CommandLine.IndexOf(
                        $normalizedPath,
                        [System.StringComparison]::OrdinalIgnoreCase
                    ) -ge 0)
                )
            }
    )

    foreach ($process in $processes)
    {
        Write-Warning "Menghentikan proses milik instalasi: $($process.Name) (PID $($process.ProcessId))"
        Stop-Process -Id $process.ProcessId -Force -ErrorAction SilentlyContinue
    }

    Start-Sleep -Seconds 2
}

function Remove-InstallationFolder
{
    param(
        [Parameter(Mandatory = $true)]
        [string]$FolderPath
    )

    $removed = $false
    $lastError = $null

    for ($attempt = 1; $attempt -le 5; $attempt++)
    {
        try
        {
            [GC]::Collect()
            [GC]::WaitForPendingFinalizers()

            Remove-Item -LiteralPath $FolderPath -Recurse -Force -ErrorAction Stop
            $removed = $true
            break
        }
        catch
        {
            $lastError = $_
            Write-Warning "Penghapusan biasa gagal (percobaan $attempt dari 5): $FolderPath"
            Start-Sleep -Seconds 2
        }
    }

    if ($removed)
    {
        return
    }

    Write-Host ""
    Write-Warning "Folder masih terkunci atau akses file ditolak."
    Write-Host "Mode paksa hanya akan menghentikan proses yang executable atau command line-nya"
    Write-Host "menunjuk ke dalam folder instalasi yang sedang dibersihkan."
    Write-Host "Proses XAMPP/POS di lokasi lain tidak akan dihentikan."
    Write-Host ""

    $forceConfirmation = Read-Host "Ketik PAKSA untuk mencoba membuka kunci dan menghapus folder ini"

    if ($forceConfirmation -cne "PAKSA")
    {
        throw "Penghapusan dibatalkan oleh pengguna. Folder tetap dipertahankan: $FolderPath"
    }

    Stop-ProcessesOwnedByInstallation -InstallationPath $FolderPath

    Write-Host "Menghapus atribut ReadOnly dan memperbaiki izin folder..."
    & attrib.exe -R "$FolderPath\*" /S /D 2>&1 | ForEach-Object { Write-Host $_ }

    & takeown.exe /F "$FolderPath" /R /D Y 2>&1 | ForEach-Object { Write-Host $_ }

    if ($LASTEXITCODE -ne 0)
    {
        throw "takeown gagal. Jalankan CLEANUP-AMINMART.bat dengan Run as administrator."
    }

    & icacls.exe "$FolderPath" /grant "*S-1-5-32- Administrators:(OI)(CI)F" /T /C 2>&1 |
        ForEach-Object { Write-Host $_ }

    if ($LASTEXITCODE -ne 0)
    {
        & icacls.exe "$FolderPath" /grant "*S-1-5-32-544:(OI)(CI)F" /T /C 2>&1 |
            ForEach-Object { Write-Host $_ }
    }

    for ($attempt = 1; $attempt -le 5; $attempt++)
    {
        try
        {
            [GC]::Collect()
            [GC]::WaitForPendingFinalizers()

            Remove-Item -LiteralPath $FolderPath -Recurse -Force -ErrorAction Stop
            $removed = $true
            break
        }
        catch
        {
            $lastError = $_
            Write-Warning "Mode paksa belum berhasil (percobaan $attempt dari 5)."
            Start-Sleep -Seconds 2
        }
    }

    if (-not $removed)
    {
        throw "Folder masih tidak dapat dihapus. Kemungkinan ada proses eksternal seperti antivirus, indexing, atau proses lain yang mengunci file. Detail: $($lastError.Exception.Message)"
    }
}

foreach ($item in $targets)
{
    $stopScript = Join-Path $item.FullName "deploy\windows\stop.ps1"

    if (Test-Path -LiteralPath $stopScript)
    {
        Write-Host "Menghentikan proses Aminmart Connector: $($item.FullName)"
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $stopScript -PackageRoot $item.FullName

        if ($LASTEXITCODE -ne 0)
        {
            Write-Warning "Stop script tidak berhasil sepenuhnya. Mode pembersihan akan memeriksa proses milik folder ini."
        }
    }

    Remove-InstallationFolder -FolderPath $item.FullName
    Write-Host "Berhasil dihapus: $($item.FullName)"
}

Write-Host ""
Write-Host "Pembersihan Aminmart Connector selesai."
Write-Host "XAMPP, MySQL, dan layanan POS di luar folder instalasi tidak disentuh."
