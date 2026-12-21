# Aminmart Connector — Checkpoint Pekerjaan

Dokumen ini menjadi catatan utama perubahan, error, penyebab, perbaikan, commit, dan hasil pengujian. Setiap perubahan kode berikutnya wajib disertai pembaruan dokumen ini.

## Status terakhir — 21 Desember 2026

- Branch: `main`
- Commit kode terakhir: `c278c812988ed8eac13af4e5ec751c38d209ed76`
- GitHub Actions: **SUCCESS** — [Run 50741177485](https://github.com/simfinance/aminmart-connector/actions/runs/50741177485)
- Release `windows-latest`: ZIP produksi dan checksum sudah diperbarui setelah build tersebut.
- Status di komputer pengguna: installer belum terbukti selesai. Pengujian runtime Windows masih diperlukan.

### Konfigurasi pengguna

- Aplikasi: `F:\PIA\Aminmart\AminmartConnector`
- Sumber POS: `F:\PIA\Aminmart\C\xampp\mysql\data\INVENTORY`
- Apache: 2.4.72 x64 VS18
- PHP: 8.3.38 x64 NTS
- Apache listener: TCP 4514
- PHP FastCGI: 127.0.0.1:9000
- IPv4 server terdeteksi: 192.168.21.9

## Riwayat perubahan dan error

### 1. Validasi ekstensi PHP — diperbaiki

**Error:** installer menyatakan file `php_dom.dll`, `php_simplexml.dll`, `php_xml.dll`, `php_xmlreader.dll`, dan `php_xmlwriter.dll` tidak ditemukan.

**Penyebab:** skrip menganggap fitur DOM/XML pada build PHP Windows harus tersedia sebagai DLL ekstensi terpisah.

**Perbaikan:** menghapus ekstensi bawaan tersebut dari konfigurasi tambahan dan daftar file DLL wajib. Pemeriksaan ekstensi PHP lain yang diperlukan tetap dipertahankan.

**Commit:** `6efc4a22df6bd8c33209bbb5f3c10402beb55942`

### 2. GitHub API rate limit — diperbaiki

**Error:** `API rate limit exceeded` ketika installer mengambil metadata release dari GitHub API.

**Penyebab:** pengambilan metadata melalui API anonim terkena batas permintaan pada IP bersama.

**Perbaikan:** unduh ZIP dan file `.sha256` langsung dari release, validasi format checksum, lalu verifikasi SHA-256 ZIP sebelum ekstraksi. Workflow menerbitkan ZIP beserta checksum.

**Commit installer:** `b3ef998dc1c6569e8d6c3a99117e8001faaba3dc`

**Commit workflow:** `fa8b936ec9b14343bfb99b108b0d70c2ab063660`

### 3. Modul Apache MPM Windows — diperbaiki bertahap

**Error awal:** `mod_mpm_winnt.so` tidak ditemukan di `runtime\apache\modules`.

**Penyebab:** MPM WinNT adalah MPM bawaan Apache untuk Windows, bukan modul eksternal yang perlu diperiksa atau dimuat dari file tersebut.

**Perbaikan awal:** hapus `mod_mpm_winnt.so` dari daftar modul wajib `download-runtime.ps1` dan hapus baris `LoadModule mpm_winnt_module` dari template Apache.

**Commit:** `d017f04b64a047dbc94075b2af366e803c2a7ca3`, `cc34ee5ca6cf670fbf2fa696c353e8b5600553c4`

**Error lanjutan:** tahap `install.ps1` masih meminta modul yang sama dan membentuk path modul dengan pemisah ganda.

**Perbaikan lanjutan:** hapus MPM WinNT dari daftar modul eksternal wajib dan rapikan path menjadi `modules\$module`.

**Commit:** `2a4f805c13eb5d4f168eefb5da16757a8f94769b`

### 4. PowerShell menganggap "Syntax OK" sebagai error — diperbaiki

**Error:** log menunjukkan `httpd.exe : Syntax OK` disertai `NativeCommandError`, lalu instalasi dihentikan.

**Penyebab:** Apache mengirim keluaran diagnostik melalui stderr. Pada Windows PowerShell dengan `$ErrorActionPreference = "Stop"`, keluaran native command tersebut dapat diperlakukan sebagai error PowerShell walaupun Apache melaporkan sintaks valid.

**Perbaikan di `deploy/windows/install.ps1`:**
- Simpan nilai `$ErrorActionPreference` semula.
- Gunakan `Continue` hanya selama pemanggilan validasi Apache.
- Ambil dan periksa `$LASTEXITCODE`.
- Pulihkan nilai preference semula melalui `finally`.
- Tetap gagalkan validasi jika exit code Apache bukan nol.

**Commit:** `c278c812988ed8eac13af4e5ec751c38d209ed76`

**Build:** SUCCESS — [Run 50741177485](https://github.com/simfinance/aminmart-connector/actions/runs/50741177485).

## Hasil yang sudah terbukti di komputer pengguna

Berdasarkan log terakhir:
- Paket ZIP terunduh dan SHA-256 cocok.
- Apache dan PHP berhasil diunduh serta diekstrak.
- Runtime berhasil dipasang.
- Konfigurasi Laravel berhasil disiapkan.
- Application key berhasil dibuat.
- Apache mengeluarkan pesan `Syntax OK`.

## Belum diverifikasi

- Installer menyelesaikan semua tahap.
- PHP FastCGI berjalan pada port 9000.
- Apache berjalan pada port 4514.
- Laravel berhasil membaca data POS MyISAM.
- Endpoint API berhasil diakses dari komputer lain di LAN.

## Langkah berikutnya

1. Unduh ulang `INSTALLER_AMINMART.bat` dari branch `main`.
2. Jalankan sebagai Administrator pada folder instalasi yang sama.
3. Masukkan kembali folder sumber POS yang sama.
4. Pastikan validasi Apache melewati tahap `Syntax OK` dan installer melanjutkan.
5. Setelah selesai, uji service Apache/PHP, akses port 4514, pembacaan data POS, dan endpoint API.

## Aturan pembaruan checkpoint

Setiap perubahan berikutnya harus mencatat tanggal, gejala/error, penyebab terverifikasi (pisahkan dari dugaan), file yang diubah, perbaikan, commit, status build, hasil pengujian nyata, dan hal yang belum diverifikasi. Build GitHub Actions tidak boleh disebut sebagai bukti bahwa runtime di komputer pengguna sudah berhasil.

### 5. Apache tidak membuat PID file saat startup — belum terdiagnosis

**Error yang dilaporkan**

```text
Apache tidak membuat PID file.
Periksa logs/apache-error.log,
logs/apache-start-error.log, dan
logs/apache-start-output.log.
```

**Tahap:** runtime startup, setelah konfigurasi Apache lolos validasi sintaks.

**Pemeriksaan kode awal**

- `start.ps1` menjalankan Apache dengan argumen `-k start`.
- Skrip menunggu dua detik lalu langsung memeriksa keberadaan PID file.
- Lokasi PID dikonfigurasi sebagai `runtime/apache/logs/httpd.pid`.
- Belum ada bukti dari log apakah Apache gagal bind port, gagal memuat dependency, berhenti saat startup, atau hanya terlambat membuat PID file.

**Status penyebab:** belum diketahui. Tidak ada perubahan kode startup dilakukan sebelum isi tiga log diperiksa.

**Tindakan berikutnya:** minta dan periksa isi `logs/apache-error.log`, `logs/apache-start-error.log`, dan `logs/apache-start-output.log`. Setelah penyebab terverifikasi, catat perubahan kode dan hasil build pada entri ini.
