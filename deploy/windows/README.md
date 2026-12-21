# Aminmart Connector - Panduan Instalasi Windows

Dokumen ini menjelaskan cara memasang Aminmart Connector sebagai aplikasi server mandiri di Windows. Apache dan PHP milik aplikasi ini berjalan terpisah dari XAMPP POS.

## 1. Hasil akhir

Aminmart Connector menggunakan pengaturan standar berikut:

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

Alamat IP di atas hanya contoh. Client menggunakan alamat IPv4 LAN yang sudah dimiliki server POS. Aplikasi tidak menyimpan IP server secara permanen dan tidak perlu menambahkan IP baru ke network adapter.

Listener menggunakan `0.0.0.0:4514`, sehingga menerima koneksi melalui seluruh interface IPv4 server. Atur Windows Firewall agar TCP 4514 hanya dapat diakses dari jaringan internal yang dipercaya.

## 2. Lokasi instalasi bebas

Aplikasi dapat ditempatkan pada drive lokal mana pun yang dapat ditulis, misalnya:

```text
D:\\Apps\\AminmartConnector
E:\\Services\\AminmartConnector
```

Tidak ada path yang dikunci ke drive C:. Script instalasi membentuk konfigurasi berdasarkan lokasi folder aktual.

Jangan memasang aplikasi di dalam folder database POS. Folder database POS harus tetap menjadi sumber data read-only.

## 3. Struktur folder

Setelah runtime dipasang, struktur utamanya menjadi:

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
│   │   ├── bin/
│   │   ├── conf/
│   │   ├── modules/
│   │   └── logs/
│   ├── php/
│   │   ├── php.exe
│   │   ├── php-cgi.exe
│   │   ├── php.ini
│   │   └── ext/
│   ├── downloads/
│   ├── state/
│   └── temp/
├── deploy/
│   └── windows/
└── logs/
```

Folder instalasi adalah root proyek Laravel yang berisi file `artisan`, `composer.json`, folder `app`, dan folder `public`. Folder `deploy/windows` berada di dalam root proyek tersebut.

## 4. Persyaratan

- Windows 64-bit.
- Akses internet saat mengunduh runtime.
- PowerShell tersedia.
- Microsoft Visual C++ Redistributable x64 yang sesuai dengan paket Apache dan PHP.
- PHP 8.3 x64 NTS.
- Apache Lounge 2.4.72 x64 VS18.
- File proyek Laravel 12 lengkap, termasuk folder `vendor`.

PHP NTS dipilih karena PHP dijalankan melalui FastCGI, bukan dimuat sebagai modul langsung ke Apache. Dokumentasi PHP menjelaskan bahwa NTS ditujukan untuk FastCGI/CLI, sedangkan TS digunakan untuk PHP yang dimuat sebagai modul web server.

## 5. Langkah instalasi

### Langkah 1 - Salin aplikasi

Salin seluruh repository/proyek Laravel Aminmart Connector ke folder pilihan, misalnya:

```text
D:\\Apps\\AminmartConnector
```

Pastikan file `artisan`, `composer.json`, folder `app`, dan folder `public` berada langsung di root folder tersebut. Jangan membuat subfolder `application`.

### Langkah 2 - Siapkan konfigurasi Laravel

Buat file `.env` dari `.env.example`, kemudian atur minimal:

```dotenv
APP_ENV=production
APP_DEBUG=false
APP_URL=http://SERVER-LAN-IP:4514

AMINMART_DATABASE_PATH="D:/LokasiDatabasePOS/INVENTORY"
AMINMART_INDEX_PATH="D:/Apps/AminmartConnector/storage/app/aminmart/indexes"
```

Ganti alamat IP dan path sesuai kondisi server. Pastikan `AMINMART_INDEX_PATH` berada di luar folder sumber MyISAM.

Pastikan `APP_KEY` sudah terisi. Jika belum, buat menggunakan PHP CLI dari root aplikasi:

```bat
runtime\\php\\php.exe artisan key:generate
```

### Langkah 3 - Unduh Apache dan PHP

Jalankan:

```text
deploy\\windows\\download-runtime.bat
```

Script mengunduh paket dari penyedia distribusi, memeriksa SHA-256, lalu mengekstraknya ke folder `runtime`.

Versi runtime yang dipatok:

| Komponen | Versi | Jenis |
|---|---|---|
| Apache | 2.4.72 | Windows x64, VS18 |
| PHP | 8.3.38 | Windows x64, NTS, VS16 |

Unduhan PHP berasal dari situs resmi PHP Windows. Binary Apache Windows disediakan oleh Apache Lounge; proyek Apache HTTP Server sendiri mendistribusikan source code, bukan binary Windows resmi.

Jika checksum tidak sesuai, script menghentikan proses dan menghapus arsip yang tidak cocok.

### Langkah 4 - Buat konfigurasi Apache

Jalankan:

```text
deploy\\windows\\install.bat
```

Script membuat konfigurasi Apache berdasarkan lokasi folder aktual. Listener ditetapkan pada TCP 4514 dan tidak mengubah konfigurasi XAMPP.

### Langkah 5 - Jalankan server

Jalankan:

```text
deploy\\windows\\start.bat
```

Script menjalankan PHP FastCGI pada loopback internal port 9000, kemudian menjalankan Apache Aminmart Connector pada TCP 4514.

Tidak perlu menjalankan `php artisan serve` dan tidak perlu menyalakan MySQL.

### Langkah 6 - Hentikan atau periksa status

Gunakan:

```text
deploy\\windows\\status.bat
deploy\\windows\\stop.bat
```

Script stop hanya ditujukan untuk proses runtime Aminmart Connector, bukan Apache XAMPP POS.

## 6. Port dan jaringan

Port aplikasi ditetapkan TCP 4514. Script tidak melakukan pemeriksaan port, tidak memilih port pengganti, dan tidak mengubah konfigurasi jika port sedang dipakai aplikasi lain.

Jika port 4514 sudah digunakan, Apache tidak dapat melakukan binding. Pesan kegagalan akan tercatat pada log Apache.

Buat aturan Windows Firewall untuk mengizinkan TCP 4514 hanya dari subnet atau alamat perangkat internal yang membutuhkan akses. Jangan membuka endpoint ini ke internet publik karena API belum menggunakan autentikasi token.

## 7. Direktori yang harus dapat ditulis

Akun Windows yang menjalankan Apache/PHP harus memiliki hak tulis pada:

- `storage/` Laravel.
- `bootstrap/cache/`.
- `runtime/state/`.
- `runtime/apache/logs/`.
- `logs/`.
- Folder index yang ditetapkan oleh `AMINMART_INDEX_PATH`.

Akun tersebut cukup diberi hak baca pada file sumber POS.

## 8. Keamanan dan batasan

- Jangan memodifikasi file `.frm`, `.MYD`, atau `.MYI` POS.
- Jangan menyimpan cache, index, log, atau file sementara di folder database POS.
- Jangan menjalankan MySQL tambahan.
- Jangan mengubah atau menghentikan service XAMPP POS.
- Jangan mengekspos TCP 4514 ke internet publik.
- Pastikan Microsoft Visual C++ Redistributable x64 yang diperlukan sudah terpasang.
- Validasi pembacaan data pada salinan offline sebelum menghubungkan aplikasi ke database POS aktif.

## 9. Status paket

Repository menyediakan script pengunduhan, checksum, konfigurasi Apache, dan launcher Windows. Binary Apache dan PHP diunduh saat proses penyiapan runtime, bukan disimpan sebagai file binary di Git.

Script dan konfigurasi perlu diuji pada server Windows target sebelum digunakan untuk operasional POS. Belum ada klaim bahwa proses instalasi dan startup telah berhasil diuji pada server tersebut.
