<?php

namespace App\Services\Aminmart;

use RuntimeException;

class MyisamFrmDefinitionReader
{
    private const FRM_HEADER_LENGTH = 64;

    private const FRM_MAGIC = "\xFE\x01";

    private const MYSQL_ENGINE_MYISAM = 9;

    private const COLUMN_DESCRIPTOR_LENGTH = 17;

    private const COLUMN_TYPES = [
        0 => 'DECIMAL',
        1 => 'TINYINT',
        2 => 'SMALLINT',
        3 => 'INT',
        4 => 'FLOAT',
        5 => 'DOUBLE',
        6 => 'NULL',
        7 => 'TIMESTAMP',
        8 => 'BIGINT',
        9 => 'MEDIUMINT',
        10 => 'DATE',
        11 => 'TIME',
        12 => 'DATETIME',
        13 => 'YEAR',
        14 => 'NEWDATE',
        15 => 'VARCHAR',
        16 => 'BIT',
        17 => 'TIMESTAMP2',
        18 => 'DATETIME2',
        19 => 'TIME2',
        246 => 'NEWDECIMAL',
        247 => 'ENUM',
        248 => 'SET',
        249 => 'TINYBLOB',
        250 => 'MEDIUMBLOB',
        251 => 'LONGBLOB',
        252 => 'BLOB',
        253 => 'VAR_STRING',
        254 => 'STRING',
        255 => 'GEOMETRY',
    ];

    public function __construct(
        private readonly MyisamFileReader $fileReader
    ) {
    }

    /**
     * Read column metadata from an allowlisted MyISAM table definition.
     *
     * The returned record_position is MySQL logical row metadata. It is not
     * a physical byte offset that can be applied directly to a .MYD file.
     *
     * @return array{
     *     table: string,
     *     engine: string,
     *     frm_version: int,
     *     mysql_version_id: int,
     *     row_format_code: int,
     *     record_length: int,
     *     column_count: int,
     *     columns: array<int, array{
     *         name: string,
     *         type_code: int,
     *         type: string,
     *         field_length: int,
     *         bytes_in_column: int,
     *         record_position: int,
     *         flags: int,
     *         flags_extra: int,
     *         charset: int,
     *         interval_number: int
     *     }>
     * }
     */
    public function read(string $table): array
    {
        $inspection = $this->fileReader->inspect($table);
        $definitionPath = $inspection['files']['definition']['path'];

        $stream = fopen($definitionPath, 'rb');

        if ($stream === false) {
            throw new RuntimeException(
                "Unable to open MyISAM definition file for table [{$table}]."
            );
        }

        try {
            $definition = stream_get_contents($stream);
        } finally {
            fclose($stream);
        }

        if ($definition === false || strlen($definition) < self::FRM_HEADER_LENGTH) {
            throw new RuntimeException(
                "MyISAM definition file for table [{$table}] is incomplete."
            );
        }

        if (substr($definition, 0, 2) !== self::FRM_MAGIC) {
            throw new RuntimeException(
                "MyISAM definition file for table [{$table}] has an invalid FRM signature."
            );
        }

        $header = substr($definition, 2, self::FRM_HEADER_LENGTH);

        $frmVersion = ord($header[0]);
        $engineCode = ord($header[1]);

        if ($engineCode !== self::MYSQL_ENGINE_MYISAM) {
            throw new RuntimeException(
                "Table [{$table}] does not declare the supported MyISAM engine."
            );
        }

        $ioSize = $this->readUInt16($header, 4);
        $temporaryKeyLength = $this->readUInt16($header, 12);
        $recordLength = $this->readUInt16($header, 14);
        $keyInfoLength = $this->readUInt16($header, 26);
        $rowFormatCode = ord($header[38]);
        $mysqlVersionId = $this->readUInt32($header, 49);

        if ($ioSize <= 0 || $recordLength <= 0) {
            throw new RuntimeException(
                "MyISAM definition file for table [{$table}] contains invalid layout metadata."
            );
        }

        $recordOffset = $ioSize + $temporaryKeyLength + $recordLength;
        $columnMetadataOffset = (
            intdiv($recordOffset + $keyInfoLength, $ioSize) + 1
        ) * $ioSize + 258;

        $columnCount = $this->readUInt16($definition, $columnMetadataOffset);

        if ($columnCount <= 0 || $columnCount > 4096) {
            throw new RuntimeException(
                "MyISAM definition file for table [{$table}] contains an invalid column count."
            );
        }

        $screenMetadataOffset = $columnMetadataOffset + 26 + 7;
        $this->assertRange($definition, $screenMetadataOffset, 1);

        $fieldsPerScreen = ord($definition[$screenMetadataOffset]);

        if ($fieldsPerScreen <= 0) {
            throw new RuntimeException(
                "MyISAM definition file for table [{$table}] contains invalid field-screen metadata."
            );
        }

        $columnNamesOffset = $screenMetadataOffset + 1 + 46;
        $columnNames = $this->readColumnNames(
            $definition,
            $columnNamesOffset,
            $columnCount,
            $fieldsPerScreen
        );

        $descriptorOffset = $columnNames['next_offset'] + 1;

        $columns = $this->readColumnDescriptors(
            $definition,
            $descriptorOffset,
            $columnNames['names'],
            $columnCount
        );

        return [
            'table' => strtolower(trim($table)),
            'engine' => 'MyISAM',
            'frm_version' => $frmVersion,
            'mysql_version_id' => $mysqlVersionId,
            'row_format_code' => $rowFormatCode,
            'record_length' => $recordLength,
            'column_count' => $columnCount,
            'columns' => $columns,
        ];
    }

    private function readColumnNames(
        string $definition,
        int $offset,
        int $columnCount,
        int $fieldsPerScreen
    ): array {
        $names = [];
        $columnInScreen = 0;

        for ($index = 0; $index < $columnCount; $index++) {
            if ($columnInScreen === $fieldsPerScreen) {
                $columnInScreen = 1;
                $offset += 8;

                $this->assertRange($definition, $offset, 1);

                do {
                    $this->assertRange($definition, $offset, 1);

                    $value = ord($definition[$offset]);
                    $offset++;
                } while ($value === 0x20);

                $offset += 2;
            } else {
                $columnInScreen++;
            }

            $this->assertRange($definition, $offset, 1);

            $nameLength = ord($definition[$offset]);
            $offset++;

            if ($nameLength < 2) {
                throw new RuntimeException(
                    'MyISAM definition file contains an invalid column name length.'
                );
            }

            $this->assertRange($definition, $offset, $nameLength - 1);

            $name = substr($definition, $offset, $nameLength - 1);
            $offset += $nameLength - 1;

            if ($name === '' || preg_match('/^[\x20-\x7E]+$/', $name) !== 1) {
                throw new RuntimeException(
                    'MyISAM definition file contains an invalid column name.'
                );
            }

            $names[] = $name;

            if ($index < $columnCount - 1) {
                $offset += 3;
            }
        }

        return [
            'names' => $names,
            'next_offset' => $offset,
        ];
    }

    private function readColumnDescriptors(
        string $definition,
        int $offset,
        array $columnNames,
        int $columnCount
    ): array {
        $columns = [];

        for ($index = 0; $index < $columnCount; $index++) {
            $this->assertRange(
                $definition,
                $offset,
                self::COLUMN_DESCRIPTOR_LENGTH
            );

            $descriptor = substr(
                $definition,
                $offset,
                self::COLUMN_DESCRIPTOR_LENGTH
            );

            $typeCode = ord($descriptor[13]);
            $type = self::COLUMN_TYPES[$typeCode] ?? null;

            if ($type === null) {
                throw new RuntimeException(
                    "MyISAM column [{$columnNames[$index]}] uses unsupported type code [{$typeCode}]."
                );
            }

            $bytesInColumn = ord($descriptor[3])
                + (ord($descriptor[4]) << 8);

            $recordPosition = (ord($descriptor[6]) << 8)
                + ord($descriptor[5])
                + (ord($descriptor[4]) << 16);

            $columns[] = [
                'name' => $columnNames[$index],
                'type_code' => $typeCode,
                'type' => $type,
                'field_length' => ord($descriptor[2]),
                'bytes_in_column' => $bytesInColumn,
                'record_position' => $recordPosition,
                'flags' => ord($descriptor[8]),
                'flags_extra' => ord($descriptor[9]),
                'charset' => ord($descriptor[14]),
                'interval_number' => ord($descriptor[12]),
            ];

            $offset += self::COLUMN_DESCRIPTOR_LENGTH;
        }

        return $columns;
    }

    private function readUInt16(string $data, int $offset): int
    {
        $this->assertRange($data, $offset, 2);

        return unpack('vvalue', substr($data, $offset, 2))['value'];
    }

    private function readUInt32(string $data, int $offset): int
    {
        $this->assertRange($data, $offset, 4);

        return unpack('Vvalue', substr($data, $offset, 4))['value'];
    }

    private function assertRange(
        string $data,
        int $offset,
        int $length
    ): void {
        if (
            $offset < 0
            || $length < 0
            || $offset + $length > strlen($data)
        ) {
            throw new RuntimeException(
                'MyISAM definition file ended before its metadata was complete.'
            );
        }
    }
}
