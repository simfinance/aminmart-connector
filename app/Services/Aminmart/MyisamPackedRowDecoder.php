<?php

namespace App\Services\Aminmart;

use RuntimeException;

class MyisamPackedRowDecoder
{
    /**
     * Decode a packed MyISAM row using metadata from the FRM reader.
     *
     * The initial implementation intentionally supports the field types
     * verified in the allowlisted djual table: NEWDATE, VARCHAR, DOUBLE,
     * and INT. Other field types are rejected rather than guessed.
     *
     * @param array{
     *     record_length: int,
     *     column_count: int,
     *     columns: array<int, array{
     *         name: string,
     *         type: string,
     *         bytes_in_column: int,
     *         record_position: int
     *     }>
     * } $schema
     * @return array<string, string|int|float>
     */
    public function decode(array $schema, string $payload): array
    {
        $columns = $schema['columns'] ?? [];
        $columnCount = count($columns);

        if (
            $columnCount === 0
            || $columnCount !== ($schema['column_count'] ?? null)
        ) {
            throw new RuntimeException(
                'MyISAM row schema contains an invalid column count.'
            );
        }

        $flagColumnCount = count(array_filter(
            $columns,
            fn (array $column): bool => $column['type'] !== 'VARCHAR'
        ));

        $bitmapLength = intdiv($flagColumnCount + 7, 8);

        if (strlen($payload) < $bitmapLength) {
            throw new RuntimeException(
                'MyISAM packed row ended before its field bitmap was complete.'
            );
        }

        $bitmap = substr($payload, 0, $bitmapLength);
        $offset = $bitmapLength;
        $flagIndex = 0;
        $row = [];

        foreach ($columns as $index => $column) {
            $name = $column['name'];
            $type = $column['type'];
            $width = $this->getColumnWidth(
                $schema,
                $columns,
                $index
            );

            if ($type === 'VARCHAR') {
                $row[$name] = $this->readVarchar(
                    $payload,
                    $offset,
                    $column['bytes_in_column'],
                    $name
                );

                continue;
            }

            $isZero = $this->isZeroFlagSet($bitmap, $flagIndex);
            $flagIndex++;

            if ($isZero) {
                $row[$name] = $this->zeroValue($type);

                continue;
            }

            $rawValue = $this->readPayloadBytes(
                $payload,
                $offset,
                $width,
                $name
            );

            $row[$name] = $this->decodeNumericValue(
                $type,
                $rawValue,
                $width,
                $name
            );
        }

        $this->assertBitmapPaddingIsClear(
            $bitmap,
            $flagColumnCount
        );

        if ($offset !== strlen($payload)) {
            throw new RuntimeException(
                'MyISAM packed row contains unexpected trailing bytes.'
            );
        }

        return $row;
    }

    private function getColumnWidth(
        array $schema,
        array $columns,
        int $index
    ): int {
        $currentPosition = $columns[$index]['record_position'];

        $nextPosition = $columns[$index + 1]['record_position']
            ?? ($schema['record_length'] + 1);

        $width = $nextPosition - $currentPosition;

        if ($width <= 0) {
            throw new RuntimeException(
                "MyISAM column [{$columns[$index]['name']}] has an invalid logical width."
            );
        }

        return $width;
    }

    private function readVarchar(
        string $payload,
        int &$offset,
        int $maximumLength,
        string $columnName
    ): string {
        if ($maximumLength <= 0 || $maximumLength > 255) {
            throw new RuntimeException(
                "MyISAM VARCHAR column [{$columnName}] has an unsupported maximum length."
            );
        }

        $lengthBytes = $this->readPayloadBytes(
            $payload,
            $offset,
            1,
            $columnName
        );

        $valueLength = ord($lengthBytes[0]);

        if ($valueLength > $maximumLength) {
            throw new RuntimeException(
                "MyISAM VARCHAR column [{$columnName}] exceeds its declared length."
            );
        }

        return $this->readPayloadBytes(
            $payload,
            $offset,
            $valueLength,
            $columnName
        );
    }

    private function isZeroFlagSet(
        string $bitmap,
        int $flagIndex
    ): bool {
        $byteIndex = intdiv($flagIndex, 8);
        $bitIndex = $flagIndex % 8;

        return (ord($bitmap[$byteIndex]) & (1 << $bitIndex)) !== 0;
    }

    private function zeroValue(string $type): string|int|float
    {
        return match ($type) {
            'NEWDATE' => '0000-00-00',
            'DOUBLE' => 0.0,
            'INT' => 0,
            default => throw new RuntimeException(
                "MyISAM field type [{$type}] is not supported by the packed-row decoder."
            ),
        };
    }

    private function decodeNumericValue(
        string $type,
        string $rawValue,
        int $width,
        string $columnName
    ): string|int|float {
        return match ($type) {
            'NEWDATE' => $this->decodeNewDate(
                $rawValue,
                $width,
                $columnName
            ),
            'DOUBLE' => $this->decodeDouble(
                $rawValue,
                $width,
                $columnName
            ),
            'INT' => $this->decodeInteger(
                $rawValue,
                $width,
                $columnName
            ),
            default => throw new RuntimeException(
                "MyISAM field type [{$type}] in column [{$columnName}] is not supported."
            ),
        };
    }

    private function decodeNewDate(
        string $rawValue,
        int $width,
        string $columnName
    ): string {
        if ($width !== 3) {
            throw new RuntimeException(
                "MyISAM NEWDATE column [{$columnName}] has an invalid storage width."
            );
        }

        $packedDate = unpack('Vvalue', $rawValue . "\\x00")['value'];
        $day = $packedDate & 31;
        $month = ($packedDate >> 5) & 15;
        $year = $packedDate >> 9;

        if ($packedDate === 0) {
            return '0000-00-00';
        }

        if (! checkdate($month, $day, $year)) {
            throw new RuntimeException(
                "MyISAM NEWDATE column [{$columnName}] contains an invalid date."
            );
        }

        return sprintf('%04d-%02d-%02d', $year, $month, $day);
    }

    private function decodeDouble(
        string $rawValue,
        int $width,
        string $columnName
    ): float {
        if ($width !== 8) {
            throw new RuntimeException(
                "MyISAM DOUBLE column [{$columnName}] has an invalid storage width."
            );
        }

        $value = unpack('evalue', $rawValue)['value'];

        if (! is_finite($value)) {
            throw new RuntimeException(
                "MyISAM DOUBLE column [{$columnName}] contains a non-finite value."
            );
        }

        return $value;
    }

    private function decodeInteger(
        string $rawValue,
        int $width,
        string $columnName
    ): int {
        if ($width !== 4) {
            throw new RuntimeException(
                "MyISAM INT column [{$columnName}] has an invalid storage width."
            );
        }

        $value = unpack('Vvalue', $rawValue)['value'];

        if ($value >= 0x80000000) {
            $value -= 0x100000000;
        }

        return $value;
    }

    private function readPayloadBytes(
        string $payload,
        int &$offset,
        int $length,
        string $columnName
    ): string {
        if (
            $length < 0
            || $offset + $length > strlen($payload)
        ) {
            throw new RuntimeException(
                "MyISAM packed row ended while reading column [{$columnName}]."
            );
        }

        $value = substr($payload, $offset, $length);
        $offset += $length;

        return $value;
    }

    private function assertBitmapPaddingIsClear(
        string $bitmap,
        int $flagColumnCount
    ): void {
        $usedBitsInLastByte = $flagColumnCount % 8;

        if ($usedBitsInLastByte === 0 || $bitmap === '') {
            return;
        }

        $lastByte = ord($bitmap[strlen($bitmap) - 1]);
        $unusedBitsMask = (0xFF << $usedBitsInLastByte) & 0xFF;

        if (($lastByte & $unusedBitsMask) !== 0) {
            throw new RuntimeException(
                'MyISAM packed row has unexpected bits set in its field bitmap.'
            );
        }
    }
}
