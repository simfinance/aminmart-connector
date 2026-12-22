# Aminmart Connector — Checkpoint Pekerjaan

Dokumen ini menjadi catatan utama perubahan, error, penyebab, perbaikan, commit, dan hasil pengujian. Setiap perubahan kode berikutnya wajib disertai pembaruan dokumen ini.

## Status terakhir — 21 Desember 2026

- Branch: `main`
- Commit perbaikan startup Apache: `91e9bfec4ceeca283f76d4562d10e5313f2d583b`
- Status build: menunggu hasil GitHub Actions.
- Status di komputer pengguna: belum diuji ulang dengan skrip terbaru. Pengujian runtime Windows masih diperlukan.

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

### 5. Apache tidak membuat PID file saat startup — penyebab ditemukan dan perbaikan diterapkan

**Error awal:** skrip melaporkan Apache tidak membuat PID file setelah proses startup.

**Log yang diterima dari komputer pengguna:**

```text
[mpm_winnt:error] (OS 2) The system cannot find the file specified.
AH00436: No installed service named "Apache2.4".
```

**Penyebab terverifikasi:** `start.ps1` menjalankan Apache menggunakan argumen `-k start`. Opsi tersebut meminta Apache memulai Windows Service bernama `Apache2.4`, sedangkan instalasi ini memang menjalankan Apache sebagai proses aplikasi mandiri dan tidak memasang Windows Service tersebut.

**Perbaikan di `deploy/windows/start.ps1`:**
- Hapus argumen `-k start` dari perintah Apache.
- Jalankan `httpd.exe` langsung sebagai proses mandiri melalui `Start-Process`.
- Pertahankan direktori kerja, konfigurasi, pengalihan log, dan pemeriksaan PID/proses yang sudah ada.
- Simpan PID proses awal pada pesan error agar investigasi berikutnya lebih mudah.

**Commit:** `91e9bfec4ceeca283f76d4562d10e5313f2d583b`

**Status build:** menunggu hasil GitHub Actions.

**Hasil pengujian runtime:** belum diuji ulang pada komputer pengguna. Keberhasilan build tidak membuktikan Apache sudah berjalan di Windows pengguna.

## Hasil yang sudah terbukti di komputer pengguna

Berdasarkan log sebelumnya:
- Paket ZIP terunduh dan SHA-256 cocok.
- Apache dan PHP berhasil diunduh serta diekstrak.
- Runtime berhasil dipasang.
- Konfigurasi Laravel berhasil disiapkan.
- Application key berhasil dibuat.
- Apache mengeluarkan pesan `Syntax OK`.

## Belum diverifikasi

- Skrip startup terbaru berhasil menjalankan Apache sebagai proses mandiri.
- PHP FastCGI berjalan pada port 9000.
- Apache berjalan pada port 4514.
- Laravel berhasil membaca data POS MyISAM.
- Endpoint API berhasil diakses dari komputer lain di LAN.

## Langkah berikutnya

1. Tunggu GitHub Actions menyelesaikan build commit terbaru.
2. Setelah release ZIP diperbarui, jalankan ulang installer dari branch `main` pada folder instalasi yang sama.
3. Pastikan PHP FastCGI dan Apache berjalan, lalu uji akses port 4514.
4. Uji pembacaan data POS dan endpoint API dari komputer lain di LAN.

## Aturan pembaruan checkpoint

Setiap perubahan berikutnya harus mencatat tanggal, gejala/error, penyebab terverifikasi (pisahkan dari dugaan), file yang diubah, perbaikan, commit, status build, hasil pengujian nyata, dan hal yang belum diverifikasi. Build GitHub Actions tidak boleh disebut sebagai bukti bahwa runtime di komputer pengguna sudah berhasil.

### 6. Apache Proxy Error — alamat FastCGI tergabung dengan path Windows

**Error yang dilaporkan:**

```text
500 Proxy Error
DNS lookup failure for: 127.0.0.1:9000f:
```

**Analisis:** template Apache mengatur handler sebagai `proxy:fcgi://127.0.0.1:9000` tanpa pemisah path di akhir. Karena aplikasi berada pada drive Windows `F:`, path skrip PHP berpotensi langsung tergabung ke alamat backend dan membuat Apache membaca host sebagai `127.0.0.1:9000f:`.

**Perbaikan yang diterapkan:** tambahkan trailing slash pada handler menjadi `proxy:fcgi://127.0.0.1:9000/` di `deploy/windows/apache/httpd.conf.template`.

**Commit:** `90b49647ba18e77bd58dc6783db82ff6c0a55450`

**Status build:** menunggu hasil GitHub Actions dan pembaruan release ZIP.

**Hasil pengujian runtime:** belum diuji pada komputer pengguna. Perlu verifikasi setelah installer memperbarui konfigurasi Apache dan Apache direstart.

**Catatan:** analisis ini konsisten dengan akhiran `9000f:` pada error dan path instalasi drive F:, tetapi harus dikonfirmasi melalui pengujian setelah konfigurasi diperbarui.

### 7. stop.bat memanggil Apache sebagai Windows Service — diperbaiki di skrip

**Error yang dilaporkan:**

```text
AH00436: No installed service named "Apache2.4".
```

**Penyebab terverifikasi:** `deploy/windows/stop.ps1` masih menjalankan `httpd.exe ... -k stop`, yaitu perintah kontrol Windows Service. Apache Aminmart Connector sekarang dijalankan sebagai proses mandiri, bukan Windows Service.

**Perbaikan di `deploy/windows/stop.ps1`:**
- Menghapus pemanggilan `httpd.exe -k stop`.
- Mengambil proses Apache hanya jika executable path cocok dengan runtime Apache milik instalasi ini dan command line memuat konfigurasi instalasi ini.
- Menghentikan hanya proses Apache yang cocok tersebut.
- Mempertahankan penghentian PHP FastCGI yang juga dibatasi ke executable milik instalasi ini.
- Pemeriksaan proses tersisa tetap dilakukan sebelum skrip menyatakan stop berhasil.

**Commit:** `6b0a28924fea6d3f863185e467cb67ffb973b7e4`

**Status build:** menunggu GitHub Actions.

**Hasil pengujian runtime:** belum diuji pada komputer pengguna. Pastikan setelah pembaruan, stop.bat menghentikan Apache Aminmart Connector dan tidak menghentikan Apache XAMPP/POS.


### 8. PHP FastCGI mengembalikan "No input file specified" — pemetaan SCRIPT_FILENAME diperbaiki

**Gejala:** request POST ke `/api/transaksi-cashless` dari komputer server sendiri (`192.168.21.9:4514`) menghasilkan body `No input file specified.` dan status HTTP 404.

**Bukti dari log pengguna (21 Desember 2026):**
- `application-access.log` mencatat tiga POST ke `/api/transaksi-cashless`, seluruhnya berstatus 404.
- `apache-error.log` hanya menunjukkan Apache 2.4.72 berhasil startup dan membuat worker; tidak ada error Apache saat request.
- Konfigurasi aktif menunjukkan DocumentRoot berada di `F:/PIA/Aminmart/AminmartConnector/public`, menggunakan `ProxyFCGIBackendType GENERIC`, dan handler FastCGI ke `127.0.0.1:9000/`.

**Analisis penyebab:** pesan PHP `No input file specified` menunjukkan PHP CGI tidak menemukan file skrip dari nilai `SCRIPT_FILENAME` yang diterimanya. Pada konfigurasi Windows dengan Apache mod_proxy_fcgi, path skrip dapat terbentuk dengan awalan slash yang tidak valid untuk path drive Windows. Ini konsisten dengan dokumentasi dan laporan teknis penggunaan mod_proxy_fcgi pada Windows; nilai environment yang dikirim pada runtime pengguna belum ditangkap langsung, sehingga detail bentuk path yang salah masih merupakan analisis, bukan bukti packet-level.

**Perbaikan di `deploy/windows/apache/httpd.conf.template`:**
- Pertahankan handler FastCGI dan `ProxyFCGIBackendType GENERIC`.
- Tambahkan `ProxyFCGISetEnvIf "true" SCRIPT_FILENAME "%{reqenv:DOCUMENT_ROOT}%{reqenv:SCRIPT_NAME}"` agar nilai `SCRIPT_FILENAME` dibentuk dari DocumentRoot dan SCRIPT_NAME request, bukan bentuk path hasil default yang bermasalah di Windows.

**Commit konfigurasi:** `19690650d28dc8999cc100b3b32d64abbfab0524`

**Referensi teknis:** dokumentasi Apache mod_proxy_fcgi dan laporan teknis Windows mengenai path SCRIPT_FILENAME: https://httpd.apache.org/docs/current/en/mod/mod_proxy_fcgi.html dan https://stackoverflow.com/questions/36415930/apache-mod-proxy-fcgi-and-php-fpm-php-cgi-exe-issue-no-input-file-specified

**Status build dan runtime:** belum diverifikasi setelah perubahan ini. Build GitHub Actions serta uji HTTP di komputer pengguna masih diperlukan.

**Catatan pengujian berikutnya:** jalankan ulang installer agar template menghasilkan `runtime/apache/conf/httpd.conf` terbaru, restart Apache/PHP melalui skrip aplikasi, lalu uji `GET /index.php` dan `POST /api/transaksi-cashless`. Jika masih gagal, aktifkan sementara `LogLevel warn proxy_fcgi:trace5` untuk menangkap pemetaan FastCGI tanpa menebak nilai environment.


### 9. API HTTP 500 — pembangunan indeks MyISAM melewati batas waktu PHP 30 detik

**Gejala dari log pengguna (21 Desember 2026):**

```text
PHP Fatal error: Maximum execution time of 30 seconds exceeded
app/Services/Aminmart/MyisamPackedRowDecoder.php on line 44
PHP Fatal error: Maximum execution time of 30 seconds exceeded
app/Services/Aminmart/MyisamPackedRowDecoder.php on line 151
```

**Bukti tambahan:**
- `application-access.log` mencatat POST `/api/transaksi-cashless` menghasilkan HTTP 500.
- `apache-error.log` tidak menunjukkan kegagalan startup Apache; error berasal dari PHP FastCGI.
- `AminmartTransactionFinder::findByTransactionId()` memanggil `AminmartTransactionIndex::findOffsets()`.
- Jika indeks belum tersedia/valid, `AminmartTransactionIndex::ensureIndex()` menjalankan `buildIndex()`.
- `buildIndex()` memindai seluruh record tabel `djual` dan mendekode setiap record sebelum indeks selesai diterbitkan.
- Karena eksekusi dihentikan pada 30 detik, indeks belum selesai diterbitkan; request selanjutnya dapat mengulang proses pembangunan indeks.

**Penyebab langsung terverifikasi:** batas eksekusi PHP FastCGI 30 detik menghentikan proses pembangunan indeks awal tabel MyISAM.

**Perbaikan di `deploy/windows/download-runtime.ps1`:**
- Tambahkan `max_execution_time = 300` ke konfigurasi PHP runtime.
- Tambahkan `max_input_time = 300`.
- Batas 300 detik memberi ruang bagi pemindaian awal tabel `djual` untuk menyelesaikan indeks. Setelah indeks terbangun dan valid, request berikutnya hanya mencari bucket indeks dan membaca record yang cocok.

**Commit konfigurasi:** `b65a2bc3dfef777e268bb89deed731d56073dfeb`

**Batasan/risiko yang masih perlu diuji:** jika pembangunan indeks memerlukan lebih dari 300 detik, request masih dapat timeout. Proses indeks saat ini masih sinkron dalam request pertama; belum dipindahkan ke background/CLI job. Jangan menganggap perubahan batas waktu sebagai optimasi kecepatan decoder.

**Status build dan runtime:** menunggu hasil GitHub Actions dan pengujian komputer pengguna.

**Pengujian setelah release diperbarui:**
1. Jalankan installer terbaru agar PHP runtime dan `php.ini` diperbarui.
2. Restart Aminmart Connector agar PHP FastCGI membaca konfigurasi baru.
3. Kirim request API yang sama dan tunggu pembangunan indeks selesai.
4. Ulangi request yang sama; request kedua seharusnya menggunakan indeks yang sudah tersedia dan jauh lebih cepat.
5. Jika masih timeout, kirim log baru dan ukuran file `djual.MYD` (atau file data `djual` yang sesuai) agar langkah berikutnya didasarkan pada ukuran sumber sebenarnya.


### 10. Validasi Apache gagal pada instalasi server aktual — diagnostik diperbaiki

**Gejala dari log pengguna (22 Desember 2026):**
- Paket produksi berhasil diunduh dan SHA-256 cocok.
- Apache 2.4.72 x64 VS18 dan PHP 8.3.38 x64 NTS berhasil diunduh serta diekstrak.
- Konfigurasi Laravel dan application key berhasil dibuat.
- Instalasi berhenti pada tahap validasi konfigurasi Apache.
- Installer hanya menampilkan pesan umum dan tidak menampilkan pesan asli Apache.

**Lingkungan pada percobaan ini:**
- Folder aplikasi: `D:\AminmartConnector`
- Folder sumber POS: `C:\xampp\mysql\data\INVENTORY`
- IPv4 server: `192.168.44.65`

**Penyebab:** belum dapat dipastikan dari log yang tersedia. Pesan asli dari `httpd.exe -t` tidak muncul pada output yang dikirim. Visual C++ Runtime adalah salah satu kemungkinan, tetapi belum terbukti sebagai penyebab.

**Perbaikan di `deploy/windows/install.ps1`:**
- Tangkap stdout dan stderr Apache secara bersamaan.
- Simpan hasil pemeriksaan ke `logs\apache-config-test.log`.
- Tampilkan diagnostik Apache pada layar installer.
- Sertakan exit code dan lokasi log dalam pesan kegagalan.
- Jangan mengubah atau menghentikan layanan Apache/PHP XAMPP maupun POS.

**Commit:** `4d37b3fbfb50f4cae5935ab94b9268ba8019f476`

**Hasil pengujian:** perubahan skrip sudah dikirim ke branch `main`. Build dan pengujian pada Windows server aktual belum diverifikasi.

**Langkah berikutnya:** setelah paket release diperbarui, pengguna cukup menjalankan installer kembali. Jika validasi gagal, minta pengguna mengirim file `D:\AminmartConnector\logs\apache-config-test.log`. Tidak diperlukan akses PowerShell atau pemeriksaan manual dari pengguna.

**Catatan ruang lingkup:** perubahan ini meningkatkan diagnostik installer; belum menghilangkan ketergantungan Visual C++ Runtime. Pengemasan DLL runtime app-local harus dilakukan setelah pesan Apache atau dependensi yang gagal dimuat teridentifikasi, agar hanya binary yang tepat dan legal untuk redistribusi yang disertakan.


### 11. Visual C++ Runtime otomatis dan pemulihan instalasi gagal — implementasi awal

**Permintaan pengguna:** Visual C++ Runtime harus dipasang otomatis meskipun memerlukan hak Administrator. Jika ditemukan sisa instalasi yang gagal, installer harus melakukan recovery otomatis agar pengguna tidak perlu membersihkan folder atau menjalankan perintah manual.

**Perubahan yang diterapkan:**

- `INSTALLER_AMINMART.bat` memeriksa hak Administrator dan meminta elevasi UAC satu kali sebelum proses unduh, penggantian folder, dan pemasangan prerequisite.
- `deploy/windows/download-runtime.ps1` memeriksa registry Visual C++ Redistributable x64. Jika belum terpasang atau versinya di bawah minimum 14.50, installer mengunduh paket resmi Microsoft dari `https://aka.ms/vc14/vc_redist.x64.exe`.
- File VC++ diverifikasi menggunakan Authenticode; instalasi dijalankan silent dengan `/install /quiet /norestart`. Exit code 0, 1638, dan 3010 ditangani secara khusus. Setelah pemasangan, registry diperiksa kembali.
- File baru `deploy/windows/recover-installation.ps1` menghentikan hanya proses milik Aminmart Connector pada target baru, mengarantina folder instalasi gagal, lalu memulihkan backup instalasi sebelumnya yang valid jika tersedia.
- Jika tidak ada backup (misalnya instalasi pertama), folder gagal tidak dihapus; folder dipindahkan ke nama `.failed-timestamp` agar log dan bukti kegagalan tetap tersimpan.
- Installer utama memanggil recovery otomatis ketika konfigurasi aplikasi gagal.
- `prepare-installation.ps1` memvalidasi keberadaan skrip recovery sebelum mengganti instalasi.

**Batas keselamatan:** recovery hanya menyentuh folder target Aminmart Connector dan proses yang teridentifikasi milik instalasi tersebut. Folder sumber MyISAM POS, XAMPP, dan proses aplikasi lain tidak menjadi target recovery.

**Commit terkait:**
- VC++ Runtime otomatis: `200538b4bed546349bcb41f2b6700948e965da79`
- Elevasi dan pemanggilan recovery: `4a2db27711bdf4dd9e42f058d1837cac964d3bd5`
- Skrip recovery baru: `f14e5c8a836aeb4f0279605ebf53fa73b2c1da66`
- Koreksi jalur recovery dan petunjuk prerequisite: `b04077e889ed60e48cda4a9c24d8219f30aedb53`
- Installer mendelegasikan recovery ke installer utama: `2204ecacd06b967b535d0a6509f2e53c42936d80`
- Validasi skrip recovery dalam paket: `39a412a286b240d32a91c768bbf688322d78345d`
- Perbaikan pembacaan exit code recovery pada batch: `b2f56c33968e8fae687bc5d90ddf9ca6d0b71055`

**Status pengujian:** perubahan sudah dikirim ke branch `main`. GitHub Actions dan pengujian runtime Windows belum diverifikasi. Belum boleh dinyatakan siap produksi sampai workflow selesai dan skenario recovery diuji pada runner Windows.

**Catatan penting:** jika pemasangan VC++ mengembalikan exit code 3010, installer memberi peringatan bahwa restart Windows diperlukan. Karena opsi yang digunakan adalah `/norestart`, installer tidak memaksa restart server yang sedang memproses transaksi.


### 12. Preflight runtime sebelum menyentuh instalasi lama — diterapkan

**Masalah risiko:** sebelumnya `prepare-installation.ps1` menghentikan dan memindahkan instalasi lama setelah hanya memvalidasi isi ZIP. Runtime Apache/PHP baru baru diunduh pada tahap berikutnya. Jika unduhan runtime atau validasi Apache gagal, server sudah kehilangan layanan lama.

**Perbaikan di `deploy/windows/prepare-installation.ps1`:**
- Setelah paket diekstrak ke folder staging, jalankan `download-runtime.ps1` pada staging terlebih dahulu.
- Periksa PHP CLI, seluruh ekstensi wajib, dan executable PHP FastCGI.
- Jalankan `install.ps1` pada staging untuk membentuk konfigurasi Apache dan menjalankan `httpd.exe -t`.
- Semua preflight harus lulus sebelum proses lama dihentikan atau folder target dipindahkan.
- Jika preflight gagal, folder instalasi lama tidak disentuh.

**Perbaikan di `deploy/windows/download-runtime.ps1`:**
- Tambahkan pemeriksaan Windows 64-bit.
- Tolak Windows dengan versi utama di bawah 10 (baseline Windows 10 / Windows Server 2016) sebelum memasang runtime.

**Perbaikan di `INSTALLER_AMINMART.bat`:**
- Deteksi elevasi menggunakan Windows Security Principal, bukan `net session`, untuk menghindari ketergantungan pada status layanan Server.

### 13. CI menguji runtime Windows sebelum menerbitkan release — diterapkan

**Perubahan di `.github/workflows/build-windows-distribution.yml`:**
- Workflow menjalankan skrip runtime installer yang sama dengan installer produksi.
- Uji PHP CLI dan pemuatan ekstensi wajib.
- Uji executable PHP FastCGI.
- Jalankan validasi konfigurasi Apache melalui `install.ps1`.
- Jalankan PHP FastCGI dan pastikan listener lokal TCP 9000 berhasil dibuka.
- Runtime sementara dibuang sebelum ZIP aplikasi dibuat, sehingga paket aplikasi tidak membundel salinan runtime hasil CI.
- Release hanya diterbitkan jika langkah validasi runtime tersebut lulus.

**Batas pengujian:** CI menguji binary dan konfigurasi runtime pada runner Windows, tetapi belum menjalankan endpoint Laravel dengan folder MyISAM POS aktual atau menguji kompatibilitas terhadap setiap varian Windows Server. Itu tetap membutuhkan uji integrasi terkontrol di luar server transaksi.

**Commit perubahan:**
- Preflight staging: `5c687ff5e770ff9124bfbfd5c37c5f27e81a2165`
- CI runtime tests: `189db3219f3be702599b8f21435ef76467a4b0a7`
- Deteksi elevasi: `6fbe797e01bec9b009d0dce1f914a7372186ec30`
- Preflight OS: `e42b6473adc6c6f3ec8a88de7f68df41a3abca79`

**Status build:** menunggu hasil workflow pada commit terbaru. Belum ada bukti pengujian runtime di server aktual.


### 14. Uji otomatis rollback instalasi — ditambahkan ke CI

**Perubahan:** workflow Windows kini membuat direktori uji terisolasi yang berisi instalasi gagal dan backup instalasi sebelumnya. Workflow menjalankan `recover-installation.ps1`, lalu memverifikasi bahwa:
- Backup sebelumnya kembali menjadi folder target.
- Marker file target berisi isi backup yang benar.
- Folder instalasi gagal tetap disimpan dengan suffix `.failed-timestamp`.

Folder simulasi dihapus setelah pemeriksaan berhasil. Pengujian ini tidak menyentuh folder aplikasi atau data POS server aktual.

**Commit:** `c10a410fb0234e9400776e468d4563943ef2fe28`

**Status:** menunggu GitHub Actions terbaru. Tes ini memvalidasi alur rollback folder dan karantina, bukan penghentian proses pada Windows Server aktual.


### 15. Visual C++ meminta restart — hentikan instalasi sebelum cutover

**Risiko:** kode awal menerima exit code 3010 dari installer VC++ (restart diperlukan) dan hanya menampilkan peringatan, lalu melanjutkan validasi Apache/PHP.

**Perbaikan:** `download-runtime.ps1` sekarang menghentikan proses staging jika VC++ mengembalikan 3010. Karena runtime diuji pada staging sebelum instalasi lama dihentikan, layanan lama tetap tidak disentuh. Pengguna perlu menjadwalkan restart server sesuai prosedur operasional, lalu menjalankan installer kembali.

**Commit:** `ddd96c4caab23bb523109cab2c4c0aadfaa415c0`

**Status pengujian:** menunggu workflow Windows terbaru.


### 16. Temuan CI recovery assertion — diperbaiki

**Hasil workflow #76:** runtime preflight lulus:
- Visual C++ Runtime terdeteksi.
- Apache dan PHP berhasil diunduh dan diekstrak.
- PHP CLI dan PHP FastCGI dapat dijalankan.
- Ekstensi PHP wajib berhasil dimuat.
- Apache mengembalikan `Syntax OK`.
- PHP FastCGI membuka listener TCP 9000.

**Kegagalan CI:** simulasi recovery berhasil mengarantina instalasi gagal dan memulihkan backup, tetapi assertion workflow gagal karena `Get-Content -Raw` menyertakan newline pada marker file sehingga perbandingan string mentah tidak cocok.

**Penyebab:** kesalahan pada assertion pengujian CI, bukan kegagalan proses recovery. Log recovery secara eksplisit menyatakan backup berhasil dipulihkan.

**Perbaikan:** pangkas whitespace marker dengan `.Trim()` sebelum dibandingkan.

**Commit perbaikan CI:** `93d2a554f7ec87e1d8108d82abef2062dc9afb2d`

**Status:** menunggu workflow baru. Release tidak diterbitkan oleh run #76 karena validasi recovery gagal.


### 17. Installer tanpa input pengguna — lokasi instalasi dan MyISAM ditetapkan

**Permintaan pengguna (22 Desember 2026):** hilangkan seluruh input lokasi saat instalasi dengan nilai tetap:
- Lokasi aplikasi: `C:\\AminmartConnector`
- Lokasi sumber MyISAM: `C:\\xampp\\mysql\\data\\INVENTORY`

**Perubahan:**
- `INSTALLER_AMINMART.bat`: menghapus prompt folder instalasi dan menetapkan `TARGET=C:\\AminmartConnector`.
- `deploy/windows/INSTALL-AMINMART.bat`: menghapus prompt folder MyISAM dan menetapkan `SOURCE_PATH=C:\\xampp\\mysql\\data\\INVENTORY`.
- Alur unduh paket, verifikasi SHA-256, preflight runtime, konfigurasi Laravel, validasi Apache, dan recovery tetap dipertahankan.
- Hak Administrator/UAC masih dapat muncul karena installer perlu memasang Visual C++ Runtime. Ini bukan input lokasi dan tidak dapat dihilangkan tanpa mengubah kebutuhan hak akses.

**Error yang diketahui:** belum ada error runtime baru. Build GitHub Actions untuk perubahan ini belum diverifikasi pada saat checkpoint ditulis.

**Batasan:** skrip konfigurasi tetap memvalidasi keberadaan `djual.frm` di folder MyISAM yang ditetapkan. Jika folder tidak ada atau struktur file berbeda, instalasi akan berhenti dengan error dan recovery akan dijalankan; tidak ada fallback atau prompt lokasi.

**Commit:** dicatat setelah pembaruan file selesai.

**Pengujian:** belum ada uji Windows Server aktual. Wajib menunggu GitHub Actions dan melakukan uji terbatas dengan salinan data POS.


**Penyempurnaan tanpa input keyboard:** perintah `pause` pada installer utama juga dihapus agar proses tidak berhenti menunggu tombol setelah berhasil maupun gagal. Dialog UAC Windows tetap muncul saat elevasi Administrator diperlukan; itu merupakan persetujuan keamanan sistem operasi, bukan pertanyaan lokasi/configurasi dari installer.

### 18. Minta lokasi MyISAM alternatif hanya jika lokasi default tidak valid

**Permintaan pengguna (22 Desember 2026):** installer tetap berjalan tanpa input dalam kondisi normal, tetapi boleh meminta lokasi alternatif jika file `djual.frm` tidak ditemukan pada lokasi default.

**Perubahan di `deploy/windows/INSTALL-AMINMART.bat`:**
- Tetapkan lokasi default `C:\\xampp\\mysql\\data\\INVENTORY`.
- Periksa keberadaan `djual.frm` sebelum menjalankan konfigurasi environment.
- Jika file ditemukan, lanjutkan tanpa prompt.
- Jika file tidak ditemukan, tampilkan peringatan dan minta satu kali lokasi folder MyISAM alternatif.
- Validasi kembali keberadaan `djual.frm` di lokasi alternatif. Jika tetap tidak ditemukan atau input kosong, hentikan instalasi sehingga mekanisme recovery installer utama dapat berjalan.
- Hapus perintah `pause` yang tersisa di installer internal agar tidak menunggu input keyboard setelah hasil instalasi.

**Error baru:** belum ada error runtime yang dilaporkan. Build workflow untuk perubahan ini masih perlu diverifikasi.

**Pengujian:** belum diuji pada Windows server aktual. Perlu memastikan jalur normal tidak meminta input dan jalur alternatif hanya muncul ketika file default tidak ditemukan.


### 19. Auto-start layanan setelah instalasi berhasil

**Permintaan pengguna (22 Desember 2026):** setelah instalasi selesai dan berhasil, Aminmart Connector langsung dijalankan otomatis tanpa pengguna perlu menjalankan `start.bat` secara manual.

**Temuan sebelum perubahan:**
- `deploy/windows/INSTALL-AMINMART.bat` hanya menyiapkan konfigurasi Apache lalu menampilkan instruksi untuk menjalankan `start.bat` secara manual.
- `deploy/windows/start.bat` masih memiliki perintah `pause`, sehingga tidak cocok dipanggil dari alur instalasi otomatis.
- `deploy/windows/install.bat` juga memiliki `pause` yang dapat menahan alur installer.

**Perubahan:**
- `deploy/windows/INSTALL-AMINMART.bat`: setelah konfigurasi Apache berhasil divalidasi, panggil `deploy/windows/start.bat` otomatis. Jika startup mengembalikan exit code gagal, installer masuk ke jalur gagal agar installer utama dapat menjalankan recovery.
- Ubah penanda tahapan installer dari 4 menjadi 5 tahap untuk memasukkan proses startup.
- `deploy/windows/start.bat`: hapus seluruh `pause`; teruskan exit code dari `start.ps1` ke pemanggil.
- `deploy/windows/install.bat`: hapus `pause` agar konfigurasi Apache tidak menunggu input keyboard.

**Verifikasi yang dilakukan pada kode:** alur batch kini memanggil startup setelah validasi konfigurasi dan memeriksa exit code. Skrip `start.ps1` yang sudah ada memulai PHP FastCGI dan Apache sebagai proses milik Aminmart Connector, lalu memeriksa proses/PID.

**Batas pengujian:** perubahan belum diuji pada Windows Server pengguna. Pemeriksaan startup yang ada memverifikasi proses dan PID, bukan melakukan HTTP health-check ke endpoint Laravel. Build GitHub Actions untuk commit perubahan ini masih harus diperiksa. Jangan menyatakan layanan terbukti dapat diakses hanya berdasarkan pemanggilan skrip.

**Commit:**
- Installer memanggil startup otomatis: `197b0af347c483ec1179b568f29b518eb5bcaad6`
- Hapus pause pada startup: `5017bbc47f58e0345d9e252a9289aab2147c9240`
- Hapus pause pada konfigurasi Apache: `3bd6d79e6981ddd543491f3b11f9a6d404336dbb`


### 20. Perintah indexing melalui PHP CLI dan script perbaikan satu kali jalan — implementasi awal

**Permintaan pengguna:** menyediakan satu script yang dapat dijalankan admin server untuk mengatasi timeout indexing tanpa instalasi ulang, tanpa mengedit kode secara manual, dan tanpa mengubah data POS.

**Perubahan yang diterapkan:**

- routes/console.php: menambahkan perintah Artisan aminmart:index. Perintah membaca definisi tabel djual, lalu memanggil service index yang sudah ada. Jika index valid, perintah selesai tanpa membangun ulang; jika belum tersedia, proses pembangunan berjalan melalui PHP CLI sehingga tidak terikat timeout HTTP.
- FIX_AMINMART_INDEXING.bat: script mandiri yang mendeteksi instalasi tetap di C:\AminmartConnector, memeriksa file aplikasi/runtime, mengunduh routes/console.php terbaru dari GitHub, memvalidasi keberadaan perintah aminmart:index, menghentikan layanan Aminmart Connector, menyimpan backup file route, menerapkan route baru, menjalankan indexing melalui PHP CLI, lalu mencoba menyalakan kembali layanan.
- Log proses indexing disimpan di C:\AminmartConnector\logs\index-build-manual.log.
- Backup route disimpan sebagai routes\console.php.before-index-update.
- Tidak ada perintah yang menulis, menghapus, atau memindahkan file .frm, .MYD, atau .MYI sumber POS.

**Commit terkait:**
- Perintah Artisan indexing: 84f3dd2c95b486ab6100f7e318e0d6334a579e9f
- Script satu kali jalan: 477f96720b4b2eca8bbe30a5737db9a3f0147ac1
- Script menerapkan patch route otomatis: cc7b9e6dc33a46deb8365b121b5affcc803b5afc
- Koreksi validasi PowerShell: 7631d52e881c73c21a55673544655e02117072f4
- Koreksi return code command: 673fe764e01a2396aa14a7f6dbb09776ce8a89bc

**Batasan penting:**
- Implementasi ini memindahkan pembangunan index ke PHP CLI agar tidak terikat timeout HTTP. Ini belum menambahkan checkpoint/resume; jika proses CLI dihentikan sebelum selesai, proses berikutnya masih dapat membangun index dari awal.
- Proses indexing masih mengandalkan sumber POS stabil. Perubahan file sumber selama indexing menyebabkan build ditolak dan index tidak diterbitkan.
- Script menargetkan lokasi tetap C:\AminmartConnector, sesuai lokasi instalasi yang diminta. Jika instalasi aktual berada di drive/folder lain, script akan berhenti dan tidak meminta input manual.
- Script mengunduh file route melalui HTTPS dari branch main. Backup route dibuat sebelum file diganti. Jika route lokal memiliki perubahan khusus, backup perlu dipertahankan untuk pemulihan.
- Script belum diuji pada Windows server pengguna. Build GitHub Actions tidak membuktikan indexing terhadap data POS aktual berhasil.

**Hasil pengujian:** belum diverifikasi. Perlu menjalankan CI untuk memastikan command dan paket tetap valid, lalu uji script pada server dengan data POS yang aman/stabil.


- Koreksi lanjutan script: ekspresi PowerShell untuk memvalidasi nama perintah menggunakan string literal single-quoted agar tidak bergantung pada escaping tanda kutip di CMD. Commit: f9fb213d110af95b468faf75b59b96c1a99f0fc1.


### 2026-12-22 — Penyesuaian lokasi script indexing

**Temuan:** Script sebelumnya hanya mencari instalasi di `C:\AminmartConnector`, sedangkan checkpoint konfigurasi terakhir mencatat instalasi pengguna berada di `F:\PIA\Aminmart\AminmartConnector`.

**Perbaikan:** `FIX_AMINMART_INDEXING.bat` sekarang mencari lokasi instalasi di kedua lokasi tersebut dan memilih lokasi pertama yang memiliki `artisan`. Tidak meminta input path kepada operator.

**Catatan:** Perubahan ini hanya memperbaiki deteksi lokasi. Script tetap menggunakan PHP CLI dari folder runtime aplikasi, membangun atau memverifikasi index melalui perintah Artisan, lalu mencoba menyalakan kembali layanan. Tidak ada pengujian yang dijalankan pada server pengguna.

**Status validasi:** Menunggu GitHub Actions untuk commit perbaikan ini. Belum ada klaim keberhasilan runtime pada server pengguna.
