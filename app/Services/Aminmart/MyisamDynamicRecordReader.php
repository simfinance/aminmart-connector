<?php

namespace App\Services\Aminmart;

use Generator;
use RuntimeException;

class MyisamDynamicRecordReader
{
    public function __construct(
        private readonly MyisamFileReader $fileReader
    ) {
    }

    /**
     * Iterate over complete, single-block records in a MyISAM dynamic data file.
     *
     * @return Generator<int, array{
     *     offset: int,
     *     block_type: int,
     *     record_length: int,
     *     payload: string
     * }>
     */
    public function scan(string $table): Generator
    {
        $inspection = $this->fileReader->inspect($table);
        $dataPath = $inspection['files']['data']['path'];
        $fileSize = $inspection['files']['data']['size'];

        $stream = fopen($dataPath, 'rb');

        if ($stream === false) {
            throw new RuntimeException(
                "Unable to open MyISAM data file for table [{$table}]."
            );
        }

        $offset = 0;

        try {
            while ($offset < $fileSize) {
                $firstByte = fread($stream, 1);

                if ($firstByte === false) {
                    throw new RuntimeException(
                        "Unable to read MyISAM data file for table [{$table}]."
                    );
                }

                if ($firstByte === '') {
                    if (feof($stream)) {
                        break;
                    }

                    throw new RuntimeException(
                        "Unexpected empty read in MyISAM data file for table [{$table}]."
                    );
                }

                $blockType = ord($firstByte);

                if ($blockType === 0) {
                    $this->skipDeletedBlock(
                        $stream,
                        $table,
                        $offset,
                        $fileSize
                    );

                    continue;
                }

                $record = $this->readRecordAfterType(
                    $stream,
                    $table,
                    $offset,
                    $fileSize,
                    $blockType
                );

                $nextOffset = $offset
                    + $this->recordHeaderLength($blockType)
                    + $record['record_length']
                    + $record['unused_length'];

                yield [
                    'offset' => $offset,
                    'block_type' => $record['block_type'],
                    'record_length' => $record['record_length'],
                    'payload' => $record['payload'],
                ];

                $offset = $nextOffset;
            }
        } finally {
            fclose($stream);
        }
    }

    /**
     * Read one complete record at a previously indexed physical file offset.
     *
     * @return array{
     *     offset: int,
     *     block_type: int,
     *     record_length: int,
     *     payload: string
     * }
     */
    public function readAtOffset(string $table, int $offset): array
    {
        if ($offset < 0) {
            throw new RuntimeException('MyISAM record offset cannot be negative.');
        }

        $inspection = $this->fileReader->inspect($table);
        $fileSize = $inspection['files']['data']['size'];
        $stream = fopen($inspection['files']['data']['path'], 'rb');

        if ($stream === false) {
            throw new RuntimeException(
                "Unable to open MyISAM data file for table [{$table}]."
            );
        }

        try {
            if ($offset >= $fileSize || fseek($stream, $offset) !== 0) {
                throw new RuntimeException(
                    "MyISAM record offset [{$offset}] is outside the data file."
                );
            }

            $firstByte = $this->readExact($stream, 1, $table);
            $blockType = ord($firstByte);

            if (! in_array($blockType, [1, 2, 3, 4], true)) {
                throw new RuntimeException(
                    "Indexed MyISAM block at offset [{$offset}] is not a supported complete record."
                );
            }

            $record = $this->readRecordAfterType(
                $stream,
                $table,
                $offset,
                $fileSize,
                $blockType
            );

            return [
                'offset' => $offset,
                'block_type' => $record['block_type'],
                'record_length' => $record['record_length'],
                'payload' => $record['payload'],
            ];
        } finally {
            fclose($stream);
        }
    }

    /**
     * @param resource $stream
     * @return array{
     *     block_type: int,
     *     record_length: int,
     *     unused_length: int,
     *     payload: string
     * }
     */
    private function readRecordAfterType(
        $stream,
        string $table,
        int $offset,
        int $fileSize,
        int $blockType
    ): array {
        if (! in_array($blockType, [1, 2, 3, 4], true)) {
            throw new RuntimeException(
                "MyISAM block type [{$blockType}] at offset [{$offset}] is not supported."
            );
        }

        $recordHeader = $this->readExact(
            $stream,
            $this->recordHeaderRemainderLength($blockType),
            $table
        );

        $recordLength = $this->readRecordLength($blockType, $recordHeader);
        $unusedLength = $this->readUnusedLength($blockType, $recordHeader);
        $headerLength = $this->recordHeaderLength($blockType);
        $nextOffset = $offset + $headerLength + $recordLength + $unusedLength;

        if (
            $recordLength <= 0
            || $nextOffset <= $offset
            || $nextOffset > $fileSize
        ) {
            throw new RuntimeException(
                "MyISAM record at offset [{$offset}] has invalid length metadata."
            );
        }

        $payload = $this->readExact($stream, $recordLength, $table);

        if ($unusedLength > 0) {
            $this->readExact($stream, $unusedLength, $table);
        }

        return [
            'block_type' => $blockType,
            'record_length' => $recordLength,
            'unused_length' => $unusedLength,
            'payload' => $payload,
        ];
    }

    /**
     * @param resource $stream
     */
    private function skipDeletedBlock(
        $stream,
        string $table,
        int &$offset,
        int $fileSize
    ): void {
        $lengthBytes = $this->readExact($stream, 3, $table);
        $blockLength = $this->readUInt24BigEndian($lengthBytes);

        if (
            $blockLength < 20
            || $blockLength % 4 !== 0
            || $offset + $blockLength > $fileSize
        ) {
            throw new RuntimeException(
                "Deleted MyISAM block at offset [{$offset}] has invalid length metadata."
            );
        }

        $this->readExact($stream, 16, $table);

        $remainingLength = $blockLength - 20;

        if ($remainingLength > 0) {
            $this->readExact($stream, $remainingLength, $table);
        }

        $offset += $blockLength;
    }

    private function recordHeaderRemainderLength(int $blockType): int
    {
        return match ($blockType) {
            1 => 2,
            2, 3 => 3,
            4 => 4,
        };
    }

    private function recordHeaderLength(int $blockType): int
    {
        return match ($blockType) {
            1 => 3,
            2, 3 => 4,
            4 => 5,
        };
    }

    private function readRecordLength(int $blockType, string $header): int
    {
        return match ($blockType) {
            1, 3 => $this->readUInt16BigEndian(substr($header, 0, 2)),
            2, 4 => $this->readUInt24BigEndian(substr($header, 0, 3)),
        };
    }

    private function readUnusedLength(int $blockType, string $header): int
    {
        return match ($blockType) {
            3 => ord($header[2]),
            4 => ord($header[3]),
            default => 0,
        };
    }

    private function readUInt16BigEndian(string $bytes): int
    {
        return (ord($bytes[0]) << 8) | ord($bytes[1]);
    }

    private function readUInt24BigEndian(string $bytes): int
    {
        return (ord($bytes[0]) << 16)
            | (ord($bytes[1]) << 8)
            | ord($bytes[2]);
    }

    /**
     * @param resource $stream
     */
    private function readExact(
        $stream,
        int $length,
        string $table
    ): string {
        if ($length === 0) {
            return '';
        }

        $content = '';

        while (strlen($content) < $length) {
            $chunk = fread($stream, $length - strlen($content));

            if ($chunk === false || $chunk === '') {
                throw new RuntimeException(
                    "MyISAM data file for table [{$table}] ended before a block was complete."
                );
            }

            $content .= $chunk;
        }

        return $content;
    }
}
