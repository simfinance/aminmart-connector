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

    Write-Host "[1/5] Menyiapkan alamat paket Windows terbaru..."
    $releaseBase = "https://github.com/simfinance/aminmart-connector/releases/download/windows-latest"
    $packageUrl = "$releaseBase/AminmartConnector-Windows.zip"
    $checksumUrl = "$releaseBase/AminmartConnector-Windows.zip.sha256"
    $checksumFile = Join-Path $work "AminmartConnector-Windows.zip.sha256"

    Write-Host "[2/5] Mengunduh paket produksi dan checksum..."
    Invoke-WebRequest -Uri $packageUrl -OutFile $zip -UseBasicParsing
    Invoke-WebRequest -Uri $checksumUrl -OutFile $checksumFile -UseBasicParsing

    $checksumText = (Get-Content -Raw -LiteralPath $checksumFile).Trim()
    if ($checksumText -notmatch "^([A-Fa-f0-9]{64})\s+\*?AminmartConnector-Windows\.zip$")
    {
        throw "File checksum paket tidak valid. Paket tidak akan dipasang."
    }

    $expectedHash = $Matches[1]
    $actualHash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash

    if ($actualHash -ine $expectedHash)
    {
        throw "Checksum paket tidak cocok. Paket unduhan tidak akan dipasang."
    }

    $release = @{ tag_name = "windows-latest" }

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
        "deploy\windows\recover-installation.ps1",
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

    # Validate the complete runtime in the staging directory before touching
    # the existing production installation.
    Write-Host "[4/6] Memasang dan memvalidasi prerequisite serta runtime pada staging..."
    $runtimeScript = Join-Path $stage "deploy\windows\download-runtime.ps1"
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $runtimeScript -PackageRoot $stage

    if ($LASTEXITCODE -ne 0)
    {
        throw "Pemeriksaan Visual C++ Runtime atau pengunduhan runtime Apache/PHP gagal. Instalasi lama tetap utuh."
    }

    $phpExe = Join-Path $stage "runtime\php\php.exe"
    $phpCgi = Join-Path $stage "runtime\php\php-cgi.exe"
    $requiredExtensions = @("curl", "fileinfo", "mbstring", "openssl", "pdo_sqlite", "sqlite3", "zip")

    & $phpExe -v
    if ($LASTEXITCODE -ne 0)
    {
        throw "PHP CLI tidak dapat dijalankan pada staging. Instalasi lama tetap utuh."
    }

    $loadedExtensions = @(& $phpExe -m 2>&1)
    if ($LASTEXITCODE -ne 0)
    {
        throw "PHP gagal memuat modul. Detail: $($loadedExtensions -join ' ')"
    }

    foreach ($extension in $requiredExtensions)
    {
        if ($loadedExtensions -notcontains $extension)
        {
            throw "Ekstensi PHP wajib '$extension' tidak berhasil dimuat. Instalasi lama tetap utuh."
        }
    }

    & $phpCgi -v
    if ($LASTEXITCODE -ne 0)
    {
        throw "PHP FastCGI tidak dapat dijalankan pada staging. Instalasi lama tetap utuh."
    }

    # Generate and validate Apache configuration against staging paths.
    $apacheInstallScript = Join-Path $stage "deploy\windows\install.ps1"
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $apacheInstallScript -PackageRoot $stage

    if ($LASTEXITCODE -ne 0)
    {
        throw "Validasi konfigurasi Apache pada staging gagal. Instalasi lama tetap utuh."
    }

    Write-Host "Runtime PHP, ekstensi wajib, dan konfigurasi Apache staging berhasil divalidasi."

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

        Write-Host "[5/6] Menghentikan hanya proses Aminmart Connector versi lama..."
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

    Write-Host "[6/6] Paket produksi berhasil disiapkan."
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
