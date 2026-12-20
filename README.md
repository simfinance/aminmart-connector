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

The connector now includes a read-only parser for the legacy MySQL `.frm` table definition. It extracts column names, MySQL type codes, declared lengths, logical record positions, and selected field flags.

The connector also includes a read-only dynamic-record scanner for complete, single-block MyISAM records. It reads each physical block header and returns the raw packed payload. Deleted blocks are skipped, while fragmented records are rejected explicitly. A schema-aware packed-row decoder converts the verified `NEWDATE`, `VARCHAR`, `DOUBLE`, and `INT` fields into column values. A transaction finder searches the decoded `F_JUAL` suffix and groups matching product rows by their complete POS transaction number. This avoids merging different full transaction numbers that happen to share the same numeric suffix.

The FRM reader, dynamic-record scanner, packed-row decoder, and transaction finder have passed the user's local Laravel/XAMPP test run. The application has not been independently executed in this development environment.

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

Configure the source directory in `.env`:

```dotenv
AMINMART_DATABASE_PATH="C:/path/to/aminmart/INVENTORY"
```

The configured directory must contain the MyISAM files for the allowed table, for example:

- `djual.frm`
- `djual.MYD`
- `djual.MYI`

Do not point this setting to a directory that the connector can write to. The connector opens source files in read-only binary mode.

## Tests

Run the test suite:

```bash
php artisan test
```

The tests use temporary files and do not require access to a live POS database.

## Safety notes

- Never modify, rename, delete, or replace original POS database files.
- Do not store logs, cache, temporary files, or generated files inside the POS database directory.
- Do not run database repair, optimization, or recovery commands against the POS source.
- A live POS database may be changing while the connector reads it. Consistent live-read behavior has not yet been established.
- Validate parser behavior against offline copies before using a live POS directory.
- The FRM logical `record_position` is metadata for MySQL's row layout; it must not be treated as a direct physical byte offset in `.MYD`.

## Transaction finder behavior

The current finder accepts the numeric `trx_id` and matches it against the suffix after the final slash in `F_JUAL`. It returns separate groups for each complete POS transaction number, with the decoded product rows inside each group. It does not yet apply `unit_id`, `mesin_id`, or `kasir_id`, because those mappings have not been confirmed.

The current implementation scans the data file sequentially for every lookup. An application-side index/cache strategy is the next development stage and is required before treating transaction lookup as a low-latency production operation.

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
