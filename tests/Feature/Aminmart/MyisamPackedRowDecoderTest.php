<?php

namespace Tests\Feature\Aminmart;

use App\Services\Aminmart\MyisamPackedRowDecoder;
use RuntimeException;
use Tests\TestCase;

class MyisamPackedRowDecoderTest extends TestCase
{
    public function test_it_decodes_verified_djual_field_types(): void
    {
        $schema = [
            'record_length' => 61,
            'column_count' => 4,
            'columns' => [
                [
                    'name' => 'TGL_JUAL',
                    'type' => 'NEWDATE',
                    'bytes_in_column' => 0,
                    'record_position' => 1,
                ],
                [
                    'name' => 'F_JUAL',
                    'type' => 'VARCHAR',
                    'bytes_in_column' => 45,
                    'record_position' => 4,
                ],
                [
                    'name' => 'JUMLAH',
                    'type' => 'DOUBLE',
                    'bytes_in_column' => 15,
                    'record_position' => 50,
                ],
                [
                    'name' => 'TUNAI',
                    'type' => 'INT',
                    'bytes_in_column' => 1,
                    'record_position' => 58,
                ],
            ],
        ];

        $packedDate = ((2026 * 16 + 5) * 32 + 1);
        $dateBytes = substr(pack('V', $packedDate), 0, 3);
        $transactionNumber = '01-260501/00018';

        $payload = chr(0b00000100)
            . $dateBytes
            . chr(strlen($transactionNumber))
            . $transactionNumber
            . pack('e', 1.5);

        $row = app(MyisamPackedRowDecoder::class)->decode(
            $schema,
            $payload
        );

        $this->assertSame('2026-05-01', $row['TGL_JUAL']);
        $this->assertSame($transactionNumber, $row['F_JUAL']);
        $this->assertSame(1.5, $row['JUMLAH']);
        $this->assertSame(0, $row['TUNAI']);
    }

    public function test_it_rejects_payloads_with_unexpected_trailing_bytes(): void
    {
        $schema = [
            'record_length' => 4,
            'column_count' => 1,
            'columns' => [
                [
                    'name' => 'TUNAI',
                    'type' => 'INT',
                    'bytes_in_column' => 1,
                    'record_position' => 1,
                ],
            ],
        ];

        $this->expectException(RuntimeException::class);

        app(MyisamPackedRowDecoder::class)->decode(
            $schema,
            chr(0) . pack('V', 1) . chr(0)
        );
    }
}
