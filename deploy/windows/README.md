# Aminmart Connector - Panduan Instalasi Windows

Dokumen ini menjelaskan pemasangan Aminmart Connector sebagai aplikasi server mandiri di Windows. Apache dan PHP milik aplikasi berjalan terpisah dari XAMPP POS.

## 1. Metode instalasi

Pengguna cukup mengunduh dan menjalankan satu file:

`INSTALLER_AMINMART.bat`

Unduh dari:

`https://raw.githubusercontent.com/simfinance/aminmart-connector/main/INSTALLER_AMINMART.bat`

Installer mengambil metadata GitHub Release, mengunduh paket produksi, memverifikasi SHA-256, memeriksa file wajib termasuk vendor/autoload.php, lalu menyiapkan source dan menjalankan konfigurasi runtime serta Apache.

Composer hanya dijalankan di GitHub Actions saat proses build. Composer tidak perlu dipasang pada server Windows. Paket ZIP diverifikasi menggunakan SHA-256 dari metadata GitHub Release sebelum diekstrak.

## 2. Persyaratan server

- Windows 64-bit.
- Windows PowerShell dan fitur Expand-Archive.
- Koneksi internet saat instalasi untuk mengunduh paket, PHP, dan Apache.
- Microsoft Visual C++ Redistributable x64 yang sesuai dengan binary runtime.

Tidak diperlukan instalasi Composer, Git, Node.js, PHP global, Apache global, atau MySQL tambahan. PHP dan Apache ditempatkan di dalam folder Aminmart Connector.

Microsoft Visual C++ Redistributable tetap menjadi prasyarat sistem Windows untuk menjalankan binary Apache/PHP. Installer tidak menghentikan atau mengubah service XAMPP/POS.

## 3. Hasil akhir

Pengaturan layanan:

- Protokol: HTTP.
- Port: TCP 4514.
- Alamat binding: 0.0.0.0.
- PHP: 8.3 x64 Non Thread Safe (NTS), melalui FastCGI.
- Apache: Apache Lounge 2.4.72 x64.
- Framework: Laravel 12.
- Database tambahan: tidak diperlukan.
- MySQL POS: tidak dijalankan, dihentikan, atau diubah.

Contoh alamat API:

```text
http://192.168.21.9:4514/api/transaksi-cashless
```

Alamat IP di atas hanya contoh. Client harus menggunakan IPv4 LAN server yang sebenarnya. Listener tetap 0.0.0.0:4514.

## 4. Lokasi instalasi

Installer meminta lokasi folder dan secara default menggunakan:

```text
C:\\AminmartConnector
```

Aplikasi dapat ditempatkan pada drive lokal lain, misalnya:

```text
D:\\Apps\\AminmartConnector
F:\\PIA\\Aminmart\\AminmartConnector
```

Jangan memasang aplikasi di dalam folder database POS.

Jika folder tujuan sudah berisi instalasi Aminmart Connector, installer akan mencoba menghentikan hanya proses Apache dan PHP yang executable serta command line-nya cocok dengan instalasi tersebut. Installer memverifikasi kedua proses sudah berhenti sebelum memindahkan folder lama menjadi backup. Jika folder tujuan bukan instalasi Aminmart, atau proses lama gagal dihentikan, installer membatalkan penggantian. Proses PHP/Apache XAMPP POS tidak menjadi target. Jika konfigurasi instalasi baru gagal, backup lama tetap tersedia.

## 5. Langkah instalasi

1. Unduh `INSTALLER_AMINMART.bat` dari URL pada bagian 1.
2. Simpan file tersebut di komputer server.
3. Klik dua kali file installer.
4. Masukkan folder instalasi yang diinginkan.
5. Tunggu paket produksi diunduh dan diekstrak.
6. Masukkan folder database MyISAM POS yang berisi `djual.frm`.
7. Tunggu runtime PHP dan Apache disiapkan serta konfigurasi Apache divalidasi.

Paket produksi harus berisi folder `vendor`. Jika dependency tidak tersedia, installer akan berhenti dan tidak meminta pengguna menjalankan Composer.

## 6. Struktur folder utama

```text
AminmartConnector/
├── app/
├── bootstrap/
├── config/
├── public/
├── routes/
├── storage/
├── vendor/
├── deploy/
│   └── windows/
├── runtime/
│   ├── apache/
│   ├── php/
│   ├── downloads/
│   ├── state/
│   └── temp/
└── logs/
```

Folder `vendor` disiapkan di GitHub Actions dan ikut dalam paket ZIP. PHP dan Apache diunduh saat instalasi dan diekstrak di dalam folder `runtime`.

## 7. Menjalankan layanan

Setelah instalasi berhasil, jalankan:

```text
deploy\\windows\\start.bat
```

Periksa status dan hentikan layanan menggunakan:

```text
deploy\\windows\\status.bat
deploy\\windows\\stop.bat
```

Installer tidak menjalankan server secara otomatis. PHP FastCGI menggunakan loopback internal 127.0.0.1:9000, sedangkan Apache menerima koneksi pada TCP 4514.

## 8. Port dan jaringan

Port aplikasi ditetapkan TCP 4514. Script tidak melakukan pemeriksaan port, tidak memilih port pengganti, dan tidak mengubah konfigurasi jika port sedang dipakai aplikasi lain.

Atur Windows Firewall agar TCP 4514 hanya dapat diakses dari jaringan internal yang dipercaya. API belum menggunakan autentikasi token dan tidak boleh diekspos ke internet publik.

## 9. Direktori yang harus dapat ditulis

Akun Windows yang menjalankan Apache/PHP harus memiliki hak tulis pada:

- `storage/` Laravel.
- `bootstrap/cache/`.
- `runtime/state/`.
- `runtime/apache/logs/`.
- `logs/`.
- Folder index yang ditetapkan oleh `AMINMART_INDEX_PATH`.

Akun tersebut cukup diberi hak baca pada file sumber POS.

## 10. Keamanan dan batasan

- Jangan memodifikasi file `.frm`, `.MYD`, atau `.MYI` POS.
- Jangan menyimpan cache, index, log, atau file sementara di folder database POS.
- Jangan menjalankan MySQL tambahan.
- Jangan mengubah atau menghentikan service XAMPP POS.
- Jangan mengekspos TCP 4514 ke internet publik.
- Pastikan Microsoft Visual C++ Redistributable x64 yang diperlukan tersedia.
- Validasi pembacaan data pada salinan offline sebelum menghubungkan aplikasi ke database POS aktif.

## 11. Status pengujian

GitHub Actions membangun paket produksi dengan Composer dan menyertakan folder `vendor`. Build berhasil hanya membuktikan paket berhasil dibuat, bukan bahwa instalasi dan startup sudah teruji pada server Windows target.

Lakukan pengujian instalasi, startup, status layanan, dan endpoint API pada server Windows sebelum digunakan untuk operasional POS.
