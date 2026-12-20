# Verified physical layout: `djual.MYD`

Source: `POS_AMIN.zip`, member `C/xampp/mysql/data/INVENTORY/djual.MYD`.

The file size in the supplied archive is 497,212,904 bytes.

## Dynamic block scan

A sequential scan of the offline file identified 1,214,604 blocks. Every block in this archive uses block type 3.

For block type 3, the four-byte header is:

- One byte: block type (`03`).
- Two bytes: packed record length, big-endian.
- One byte: unused bytes after the packed record.

The record payload begins immediately after the four-byte header. The next block begins after the payload and its unused bytes.

The connector's dynamic-record scanner currently supports complete single-block record types 1-4, skips deleted blocks of type 0, and rejects fragmented block types 5-13. The supplied `djual.MYD` copy was verified to contain only type-3 blocks.

## Verified transaction sample

The transaction number `01-260501/00018` appears in two consecutive records:

| Record offset | Block type | Packed payload length | Product code |
|---:|---:|---:|---|
| 156,440,828 | 3 | 423 bytes | 0810357 |
| 156,441,256 | 3 | 423 bytes | 1370360 |

Both records decode with the same transaction number and date:

- `TGL_JUAL`: `2026-05-01`
- `F_JUAL`: `01-260501/00018`
- `OPR`: `ADM`
- `DATEOPR`: `04-05-2026-08:29`

The two product rows decode as:

- `0810357`: `SUKRO OVEN 25GR RASA BAWANG`, `JUMLAH` = 1.0
- `1370360`: `TEH BANDULAN 160ML MELATI`, `JUMLAH` = 1.0

## Packed row layout verified for djual

The 67-column row contains 37 non-VARCHAR fields. The packed payload therefore starts with a five-byte zero-value bitmap.

For this table:

- Type `VARCHAR` fields use a one-byte length prefix followed by the actual bytes.
- Type `NEWDATE` values occupy three bytes and use MySQL's packed date representation.
- Type `DOUBLE` values occupy eight bytes and are stored as little-endian IEEE-754 values.
- Type `INT` values occupy four bytes and are stored as little-endian signed integers.
- The bitmap has one bit for each non-VARCHAR field. A set bit means the numeric/date field is zero and its bytes are omitted from the payload.

The initial packed-row decoder deliberately supports only the field types verified in this table: `NEWDATE`, `VARCHAR`, `DOUBLE`, and `INT`. It rejects unknown field types, invalid lengths, invalid dates, non-finite doubles, and unexpected trailing bytes.

## Limitations

- This validates an offline copy only.
- The scanner rejects fragmented records instead of attempting partial reconstruction.
- The decoder has not yet been run by the user in the Laravel/XAMPP environment.
- The transaction request's `unit_id`, `mesin_id`, and `kasir_id` mappings remain separate business-mapping questions.
- No live POS database access or write operation is performed.
