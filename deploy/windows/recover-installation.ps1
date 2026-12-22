param(
    [Parameter(Mandatory = $true)]
    [string]$TargetPath
)

$ErrorActionPreference = "Stop"

$target = [System.IO.Path]::GetFullPath($TargetPath)
$parent = Split-Path -Parent $target
$leaf = Split-Path -Leaf $target
$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$failedPath = Join-Path $parent ($leaf + ".failed-" + $timestamp)
$logPath = Join-Path $parent ($leaf + ".recovery.log")

$log = New-Object System.Collections.Generic.List[string]

function Write-RecoveryLog
{
    param([string]$Message)

    $line = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $Message"
    $log.Add($line)
    Write-Host $line
}

try
{
    Write-RecoveryLog "Memulai recovery instalasi Aminmart Connector."
    Write-RecoveryLog "Target: $target"

    if (Test-Path -LiteralPath $target)
    {
        $stopScript = Join-Path $target "deploy\windows\stop.ps1"

        if (Test-Path -LiteralPath $stopScript)
        {
            Write-RecoveryLog "Menghentikan proses milik Aminmart Connector pada target baru."
            try
            {
                & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $stopScript -PackageRoot $target
                if ($LASTEXITCODE -ne 0)
                {
                    Write-RecoveryLog "Peringatan: skrip stop mengembalikan exit code $LASTEXITCODE."
                }
            }
            catch
            {
                Write-RecoveryLog "Peringatan saat menghentikan proses aplikasi: $($_.Exception.Message)"
            }
        }

        Write-RecoveryLog "Mengarantina folder instalasi gagal: $failedPath"
        Move-Item -LiteralPath $target -Destination $failedPath -ErrorAction Stop
    }

    $backups = @(
        Get-ChildItem -LiteralPath $parent -Directory -Filter ($leaf + ".backup-*") -ErrorAction SilentlyContinue |
            Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName "artisan") } |
            Sort-Object LastWriteTime -Descending
    )

    if ($backups.Count -gt 0)
    {
        $backup = $backups[0].FullName
        Write-RecoveryLog "Backup valid ditemukan: $backup"
        Move-Item -LiteralPath $backup -Destination $target -ErrorAction Stop
        Write-RecoveryLog "Instalasi sebelumnya berhasil dipulihkan."
    }
    else
    {
        Write-RecoveryLog "Tidak ada backup instalasi sebelumnya. Folder gagal disimpan sebagai karantina."
    }

    Write-RecoveryLog "Recovery selesai."
}
catch
{
    Write-RecoveryLog "RECOVERY GAGAL: $($_.Exception.Message)"
    $log | Set-Content -LiteralPath $logPath -Encoding UTF8
    throw
}

$log | Set-Content -LiteralPath $logPath -Encoding UTF8
Write-Host "Log recovery: $logPath"
