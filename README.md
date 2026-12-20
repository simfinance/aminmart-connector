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

The transaction finder matches the numeric suffix in `F_JUAL` and groups product rows by their complete POS transaction number. It now uses an application-side bucketed index. The first lookup builds that index by scanning the source data file; subsequent lookups read one index bucket and seek directly to the matching physical records.

The FRM reader, dynamic-record scanner, packed-row decoder, and transaction finder have passed the user's local Laravel/XAMPP test run before the index implementation. The new index and random-access changes have been committed and require a fresh local test run. The application has not been independently executed in this development environment.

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

## Tests

Run the complete test suite:

```bash
php artisan test
```

The tests use temporary files and do not require access to a live POS database.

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

## Transaction finder behavior

The finder accepts the numeric `trx_id` and matches it against the suffix after the final slash in `F_JUAL`. It returns separate groups for each complete POS transaction number, with decoded product rows inside each group. It does not yet apply `unit_id`, `mesin_id`, or `kasir_id`, because those mappings have not been confirmed.

The first request after a source/schema fingerprint change can take longer because it builds the index. Later requests avoid decoding the entire source file. No performance benchmark has been completed yet.

## Current transaction lookup contract

The planned request format is:

```text
TRANSAKSI CASHLESS|{"trx_id":"00018","unit_id":"005","kasir_id":"S01","mesin_id":"01"}
```

The eventual response must include transaction identity, customer, product code, product name, quantity, unit, unit price, discount, line subtotal, and transaction total.

Parameter mapping is still under validation:

- `trx_id`: matched against the transaction number in `F_JUAL`.
- `unit_id`: application-side business-unit identifier; not yet mapped to a POS field.
- `mesin_id`: suspected to correspond to the prefix in `F_JUAL`; not yet confirmed.
- `kasir_id`: application-side cashier identifier; its relationship to POS `OPR` is not yet confirmed.
