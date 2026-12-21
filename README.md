# Aminmart Connector

A Laravel 12 application for reading cashless sales transactions from Aminmart POS MyISAM files.

## Current scope

The first development stage establishes a safe, read-only boundary around the original POS database files.

- Laravel 12 application.
- PHP reads MyISAM files directly; no additional MySQL server is required by this connector.
- The original POS database is treated as a read-only source.
- The source database directory is configured through the environment.
- Only explicitly allowlisted tables can be inspected.
- Initial allowlist: `djual`.

The connector includes a read-only parser for the legacy MySQL `.frm` table definition, a dynamic-record scanner for complete single-block MyISAM records, and a schema-aware packed-row decoder for the verified `NEWDATE`, `VARCHAR`, `DOUBLE`, and `INT` fields.

The transaction finder matches the numeric suffix in `F_JUAL` and groups product rows by their complete POS transaction number. It uses an application-side bucketed index. The first lookup builds that index by scanning the source data file; subsequent lookups read one index bucket and seek directly to matching physical records.

## Requirements

- PHP 8.2 or newer.
- Composer.
- PHP extensions required by Laravel, including `fileinfo`, `mbstring`, `openssl`, and `zip`.

## Installation

```bash
composer install
copy .env.example .env
php artisan key:generate
```

Configure both paths in `.env`:

```dotenv
AMINMART_DATABASE_PATH="C:/path/to/aminmart/INVENTORY"
AMINMART_INDEX_PATH="C:/path/to/connector/storage/app/aminmart/indexes"
```

The source directory must contain the MyISAM files for the allowed table:

- `djual.frm`
- `djual.MYD`
- `djual.MYI`

The index directory is created by the connector when needed. It must be writable by the connector and must remain outside the POS source directory.

## API: cashless transaction lookup

Endpoint:

```http
POST /api/transaksi-cashless
Content-Type: text/plain
Accept: application/json
```

Request body:

```text
TRANSAKSI CASHLESS|{"trx_id":"00019","tanggal":"2026-05-01","unit_id":"005","kasir_id":"S01","mesin_id":"01"}
```

All five parameters are required:

- `trx_id`: numeric transaction suffix matched against `F_JUAL`.
- `tanggal`: transaction date in `YYYY-MM-DD` format. It is matched against the date segment in `F_JUAL`.
- `unit_id`: unit identifier supplied by the caller and returned in the request metadata.
- `kasir_id`: cashier identifier supplied by the caller and returned in the request metadata.
- `mesin_id`: machine prefix matched against the part of `F_JUAL` before the hyphen.

The current `djual` parser does not expose a confirmed source-column mapping for `unit_id` or `kasir_id`. For that reason, the API validates and echoes those values but does not claim to verify them against POS rows. The machine filter is applied to the `F_JUAL` prefix. Do not treat unit or cashier as source-verified until their POS field mapping is established.

Example success response:

```json
{
    "success": true,
    "message": "Transaksi berhasil ditemukan.",
    "request": {
        "trx_id": "00019",
        "tanggal": "2026-05-01",
        "unit_id": "005",
        "kasir_id": "S01",
        "mesin_id": "01"
    },
    "data": {
        "transaction_count": 1,
        "transactions": [
            {
                "transaction_number": "01-260501/00019",
                "item_count": 1,
                "items": []
            }
        ]
    }
}
```

The `items` array contains the decoded source fields for each product row, including `JUMLAH` when present in the source record. The example above illustrates the response shape only; it is not a sample of an actual transaction result.

HTTP status codes:

- `200`: matching transaction found.
- `404`: no transaction matches the transaction ID, date, and machine.
- `422`: invalid request format, missing parameter, or invalid parameter value.
- `500`: source read or parsing failure. Detailed internal exception messages are logged server-side and are not returned to the caller.

The endpoint currently has no API-token authentication. Keep it on a trusted internal network and add authentication before exposing it to untrusted networks.

## Tests

Run the complete test suite:

```bash
php artisan test
```

The tests should use temporary files and do not require access to a live POS database.

## Sidecar transaction index

- The first lookup builds 256 hash buckets under `AMINMART_INDEX_PATH`. The initial build still requires one full sequential scan of `djual.MYD`.
- Each index entry stores the full `F_JUAL` value and the physical byte offset of its source record.
- A later lookup reads only the bucket assigned to the requested numeric transaction ID, then reads matching records directly by offset.
- Index construction uses a temporary directory and publishes the completed directory by rename. A file lock prevents simultaneous requests from building the same index at once.
- The index fingerprint includes the source path, file size, modification/change timestamps, inode/device metadata, and a schema fingerprint. A changed fingerprint selects a new index directory.
- This is metadata-based invalidation, not a cryptographic content check. It cannot guarantee detection of every possible in-place source change, especially on filesystems with coarse timestamp resolution.
- An interrupted build is not published as a complete index. Temporary index files are kept outside the POS source directory.

## Safety notes

- Never modify, rename, delete, or replace original POS database files.
- Do not store logs, cache, temporary files, or generated files inside the POS database directory.
- Do not run database repair, optimization, or recovery commands against the POS source.
- A live POS database may be changing while the connector reads it. Consistent live-read behavior has not yet been established.
- Build and validate the index against a stable offline copy before considering any live POS use.
- The FRM logical `record_position` is metadata for MySQL's row layout; it must not be treated as a direct physical byte offset in `.MYD`.

## Current implementation status

The FRM reader, dynamic-record scanner, packed-row decoder, transaction finder, and index have been developed against the supplied POS sample. The user must run the Laravel test suite locally after pulling changes. The application has not been independently executed in this development environment.


## Penerapan Windows Portable

Instalasi server Windows menggunakan satu file `INSTALLER_AMINMART.bat`:

`https://raw.githubusercontent.com/simfinance/aminmart-connector/main/INSTALLER_AMINMART.bat`

Installer mengunduh paket produksi dari GitHub Releases. Paket tersebut sudah berisi source Laravel dan folder `vendor` hasil Composer install yang dijalankan di GitHub Actions. Composer, Git, dan Node.js tidak perlu dipasang di server.

PHP 8.3 NTS dan Apache Lounge diunduh saat instalasi, lalu ditempatkan di dalam folder `runtime` Aminmart Connector. Tidak ada MySQL tambahan dan konfigurasi Apache XAMPP POS tidak diubah. Microsoft Visual C++ Redistributable x64 yang sesuai tetap menjadi prasyarat runtime Windows.

Pengaturan jaringan tetap TCP 4514 dengan binding `0.0.0.0`. Client menggunakan alamat IPv4 LAN server yang sebenarnya. Batasi akses TCP 4514 melalui Windows Firewall hanya untuk jaringan internal yang dipercaya. API belum menggunakan token autentikasi dan tidak boleh diekspos ke internet publik.

Panduan lengkap tersedia di [deploy/windows/README.md](deploy/windows/README.md). Build paket produksi dijalankan otomatis melalui GitHub Actions dan dipublikasikan sebagai asset pada GitHub Release `windows-latest`.
