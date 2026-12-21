param(
    [Parameter(Mandatory = $true)]
    [string]$TargetPath
)

$ErrorActionPreference = "Stop"

$target = [System.IO.Path]::GetFullPath($TargetPath)
$parent = Split-Path -Parent $target

if ([string]::IsNullOrWhiteSpace($parent))
{
    throw "Folder instalasi tidak valid."
}

if (-not (Test-Path -LiteralPath $parent))
{
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
}

$work = Join-Path $env:TEMP ("AminmartInstall-" + [guid]::NewGuid().ToString("N"))
$extract = Join-Path $work "extract"
$zip = Join-Path $work "AminmartConnector-Windows.zip"
$stage = Join-Path $work "package"
$backup = $target + ".backup-" + (Get-Date -Format "yyyyMMdd-HHmmss")

try
{
    New-Item -ItemType Directory -Path $work -Force | Out-Null

    Write-Host "[1/5] Mengambil metadata paket Windows terbaru..."
    $releaseApi = "https://api.github.com/repos/simfinance/aminmart-connector/releases/tags/windows-latest"
    $release = Invoke-RestMethod -Uri $releaseApi -Headers @{
        "Accept" = "application/vnd.github+json"
        "User-Agent" = "Aminmart-Connector-Installer"
    }

    $asset = $release.assets |
        Where-Object { $_.name -eq "AminmartConnector-Windows.zip" } |
        Select-Object -First 1

    if ($null -eq $asset)
    {
        throw "Asset AminmartConnector-Windows.zip tidak ditemukan pada GitHub Release."
    }

    if ([string]::IsNullOrWhiteSpace($asset.digest) -or $asset.digest -notmatch "^sha256:[A-Fa-f0-9]{64}$")
    {
        throw "GitHub Release tidak menyediakan SHA-256 yang valid untuk paket."
    }

    Write-Host "[2/5] Mengunduh paket produksi..."
    Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $zip -UseBasicParsing

    $actualHash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
    $expectedHash = $asset.digest.Substring(7)

    if ($actualHash -ine $expectedHash)
    {
        throw "Checksum paket tidak cocok. Paket unduhan tidak akan dipasang."
    }

    Write-Host "[3/5] Memvalidasi isi paket..."
    Expand-Archive -LiteralPath $zip -DestinationPath $extract -Force

    $source = $extract

    if (-not (Test-Path -LiteralPath (Join-Path $source "artisan")))
    {
        $candidate = Get-ChildItem -LiteralPath $extract -Directory |
            Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName "artisan") } |
            Select-Object -First 1

        if ($null -ne $candidate)
        {
            $source = $candidate.FullName
        }
    }

    $requiredFiles = @(
        "artisan",
        "composer.json",
        ".env.example",
        "vendor\autoload.php",
        "public\index.php",
        "deploy\windows\INSTALL-AMINMART.bat",
        "deploy\windows\configure-environment.ps1",
        "deploy\windows\download-runtime.bat",
        "deploy\windows\download-runtime.ps1",
        "deploy\windows\install.bat",
        "deploy\windows\install.ps1",
        "deploy\windows\start.ps1",
        "deploy\windows\stop.ps1",
        "deploy\windows\apache\httpd.conf.template"
    )

    foreach ($relativePath in $requiredFiles)
    {
        if (-not (Test-Path -LiteralPath (Join-Path $source $relativePath) -PathType Leaf))
        {
            throw "File wajib tidak ditemukan dalam paket: $relativePath"
        }
    }

    New-Item -ItemType Directory -Path $stage -Force | Out-Null
    Get-ChildItem -LiteralPath $source -Force |
        Copy-Item -Destination $stage -Recurse -Force

    if (Test-Path -LiteralPath (Join-Path $stage ".env"))
    {
        Remove-Item -LiteralPath (Join-Path $stage ".env") -Force
    }

    if (Test-Path -LiteralPath $target)
    {
        if (-not (Test-Path -LiteralPath (Join-Path $target "artisan")))
        {
            throw "Folder tujuan sudah ada tetapi bukan instalasi Aminmart Connector. Pilih folder lain agar data tidak tertimpa."
        }

        $oldStop = Join-Path $target "deploy\windows\stop.ps1"

        if (-not (Test-Path -LiteralPath $oldStop))
        {
            throw "Instalasi lama tidak memiliki stop.ps1. Folder lama tidak akan diganti."
        }

        Write-Host "[4/5] Menghentikan hanya proses Aminmart Connector versi lama..."
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $oldStop -PackageRoot $target

        if ($LASTEXITCODE -ne 0)
        {
            throw "Layanan Aminmart Connector lama gagal dihentikan. Folder lama tidak diubah."
        }

        Write-Host "Mencadangkan instalasi lama ke: $backup"

        $moveSucceeded = $false
        $moveError = $null

        for ($attempt = 1; $attempt -le 8; $attempt++)
        {
            try
            {
                [GC]::Collect()
                [GC]::WaitForPendingFinalizers()

                Move-Item -LiteralPath $target -Destination $backup -ErrorAction Stop
                $moveSucceeded = $true
                break
            }
            catch
            {
                $moveError = $_
                Write-Warning "Folder masih terkunci (percobaan $attempt dari 8). Menunggu sebelum mencoba kembali..."
                Start-Sleep -Seconds 3
            }
        }

        if (-not $moveSucceeded)
        {
            throw "Folder instalasi lama masih digunakan proses lain sehingga tidak dapat dicadangkan. Tutup jendela Explorer/terminal yang sedang membuka folder instalasi, lalu jalankan CLEANUP-AMINMART.bat. Detail: $($moveError.Exception.Message)"
        }
    }

    try
    {
        Move-Item -LiteralPath $stage -Destination $target
    }
    catch
    {
        if ((Test-Path -LiteralPath $backup) -and -not (Test-Path -LiteralPath $target))
        {
            Move-Item -LiteralPath $backup -Destination $target
        }

        throw
    }

    Write-Host "[5/5] Paket produksi berhasil disiapkan."
    Write-Host "Folder instalasi: $target"
    Write-Host "Versi paket     : $($release.tag_name)"
    Write-Host "SHA-256         : $actualHash"

    if (Test-Path -LiteralPath $backup)
    {
        Write-Host "Backup lama     : $backup"
    }
}
finally
{
    if (Test-Path -LiteralPath $work)
    {
        Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
    }
}
