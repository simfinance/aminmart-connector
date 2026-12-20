# Verified metadata: \`djual.frm\`

Source: \`POS_AMIN.zip\`, member \`C/xampp/mysql/data/INVENTORY/djual.frm\`.

This document records metadata extracted from the supplied archive. It is not a physical \`.MYD\` row layout and must not be used to seek directly to byte positions in the data file.

## Table-level metadata

| Property | Extracted value |
|---|---:|
| FRM signature | \`FE 01\` |
| FRM version | 10 |
| Legacy engine code | 9 (MyISAM) |
| MySQL version ID | 50051 (MySQL 5.0.51) |
| Record length metadata | 2,130 bytes |
| Column count | 67 |
| Row format code | 0 (DEFAULT) |
| Database option charset | \`latin1\` (from supplied database option file) |

## Column metadata

\`record_position\` below is the logical record-position value stored in the FRM descriptor. MyISAM dynamic-row records may pack variable-length fields; this value is not a physical offset in \`.MYD\`.

| # | Column | Type code | Type | Bytes in column | Record position |
|---:|---|---:|---|---:|---:|
| 1 | TGL_JUAL | 14 | NEWDATE | 10 | 1 |
| 2 | JT_TEMPO | 14 | NEWDATE | 10 | 4 |
| 3 | F_JUAL | 15 | VARCHAR | 45 | 7 |
| 4 | F_ORDER | 15 | VARCHAR | 45 | 53 |
| 5 | CODESUP | 15 | VARCHAR | 15 | 99 |
| 6 | CODELG | 15 | VARCHAR | 36 | 115 |
| 7 | ACC | 15 | VARCHAR | 9 | 152 |
| 8 | KODE_BRG | 15 | VARCHAR | 30 | 162 |
| 9 | SATUAN | 15 | VARCHAR | 45 | 193 |
| 10 | DISC1 | 5 | DOUBLE | 6 | 239 |
| 11 | DISC2 | 5 | DOUBLE | 6 | 247 |
| 12 | DISC3 | 5 | DOUBLE | 6 | 255 |
| 13 | DISC_RP | 5 | DOUBLE | 10 | 263 |
| 14 | HRG_BELI | 5 | DOUBLE | 15 | 271 |
| 15 | JUMLAH | 5 | DOUBLE | 15 | 279 |
| 16 | TUNAI | 3 | INT | 1 | 287 |
| 17 | PPN | 5 | DOUBLE | 6 | 291 |
| 18 | JFPPN | 3 | INT | 1 | 299 |
| 19 | LAMA | 5 | DOUBLE | 4 | 303 |
| 20 | ISI | 5 | DOUBLE | 10 | 311 |
| 21 | GRUP | 15 | VARCHAR | 9 | 319 |
| 22 | kode_sls | 15 | VARCHAR | 15 | 329 |
| 23 | PROFIT | 5 | DOUBLE | 15 | 345 |
| 24 | HRG_JUAL | 5 | DOUBLE | 15 | 353 |
| 25 | CATATAN | 15 | VARCHAR | 210 | 361 |
| 26 | OPR | 15 | VARCHAR | 45 | 572 |
| 27 | DATEOPR | 15 | VARCHAR | 48 | 618 |
| 28 | BARCODE | 15 | VARCHAR | 45 | 667 |
| 29 | STATUS | 15 | VARCHAR | 3 | 713 |
| 30 | TGL_UPLOAD | 15 | VARCHAR | 3 | 717 |
| 31 | FLAG | 15 | VARCHAR | 3 | 721 |
| 32 | URUTAN | 3 | INT | 11 | 725 |
| 33 | EXP1 | 15 | VARCHAR | 15 | 729 |
| 34 | NAMA_BRG | 15 | VARCHAR | 150 | 745 |
| 35 | NAMA_LG | 15 | VARCHAR | 105 | 896 |
| 36 | NAMA_ACC | 15 | VARCHAR | 105 | 1002 |
| 37 | NAMA_SUP | 15 | VARCHAR | 105 | 1108 |
| 38 | NAMA_SALES | 15 | VARCHAR | 105 | 1214 |
| 39 | ALAMAT_LG | 15 | VARCHAR | 225 | 1320 |
| 40 | NAMA_EXP1 | 15 | VARCHAR | 105 | 1546 |
| 41 | ALAMAT_EXP1 | 15 | VARCHAR | 105 | 1652 |
| 42 | TRX | 3 | INT | 1 | 1758 |
| 43 | F_PAJAK | 15 | VARCHAR | 75 | 1762 |
| 44 | SUB_MERK | 15 | VARCHAR | 15 | 1838 |
| 45 | NO_PROMO | 15 | VARCHAR | 36 | 1854 |
| 46 | ONGKIR | 5 | DOUBLE | 10 | 1891 |
| 47 | DP | 5 | DOUBLE | 10 | 1899 |
| 48 | CASH | 5 | DOUBLE | 12 | 1907 |
| 49 | CASH_BP | 5 | DOUBLE | 10 | 1915 |
| 50 | VOUCHER | 5 | DOUBLE | 10 | 1923 |
| 51 | CARD | 5 | DOUBLE | 12 | 1931 |
| 52 | KODE_CARD | 15 | VARCHAR | 15 | 1939 |
| 53 | NAMA_CARD | 15 | VARCHAR | 75 | 1955 |
| 54 | CHARGE | 5 | DOUBLE | 6 | 2031 |
| 55 | N_CHARGE | 5 | DOUBLE | 10 | 2039 |
| 56 | AMBIL_POINT | 5 | DOUBLE | 6 | 2047 |
| 57 | DAPAT_POINT | 5 | DOUBLE | 6 | 2055 |
| 58 | NILAI_POINT | 5 | DOUBLE | 10 | 2063 |
| 59 | KURS_POINT | 5 | DOUBLE | 7 | 2071 |
| 60 | KONSI | 3 | INT | 1 | 2079 |
| 61 | VOUCHER_B | 5 | DOUBLE | 10 | 2083 |
| 62 | J_CARD | 3 | INT | 1 | 2091 |
| 63 | DONASI | 5 | DOUBLE | 6 | 2095 |
| 64 | RAFRAKSI | 3 | INT | 1 | 2103 |
| 65 | COD | 5 | DOUBLE | 10 | 2107 |
| 66 | D_RAFRAKSI | 5 | DOUBLE | 7 | 2115 |
| 67 | F_PPN | 5 | DOUBLE | 7 | 2123 |

## Important interpretation notes

- \`JUMLAH\` is declared as MySQL type code 5 (\`DOUBLE\`), with 15 bytes-in-column metadata and logical record position 279.
- The table definition identifies the product quantity field. The physical value still needs to be decoded from MyISAM's packed row representation.
- VARCHAR columns and the table's DEFAULT row-format setting mean that assuming a simple fixed sequence of field bytes in \`.MYD\` is unsafe.
- The next implementation stage must decode MyISAM row headers and packed fields, then compare decoded values with known transaction samples from the archive.
