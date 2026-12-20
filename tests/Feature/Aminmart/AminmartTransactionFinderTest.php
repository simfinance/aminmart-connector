<?php

namespace Tests\Feature\Aminmart;

use App\Services\Aminmart\AminmartTransactionFinder;
use App\Services\Aminmart\MyisamDynamicRecordReader;
use App\Services\Aminmart\MyisamFrmDefinitionReader;
use App\Services\Aminmart\MyisamPackedRowDecoder;
use InvalidArgumentException;
use Tests\TestCase;

class AminmartTransactionFinderTest extends TestCase
{
    public function test_it_groups_matching_rows_by_full_pos_transaction_number(): void
    {
        $schema = [
            'table' => 'djual',
            'column_count' => 1,
            'columns' => [],
        ];

        $definitionReader = $this->mock(MyisamFrmDefinitionReader::class);
        $definitionReader->shouldReceive('read')
            ->once()
            ->with('djual')
            ->andReturn($schema);

        $recordReader = $this->mock(MyisamDynamicRecordReader::class);
        $recordReader->shouldReceive('scan')
            ->once()
            ->with('djual')
            ->andReturn($this->records([
                'row-1',
                'row-2',
                'row-3',
            ]));

        $rowDecoder = $this->mock(MyisamPackedRowDecoder::class);
        $rowDecoder->shouldReceive('decode')
            ->once()
            ->with($schema, 'row-1')
            ->andReturn([
                'F_JUAL' => '01-260501/00018',
                'KODE_BRG' => '0810357',
                'NAMA_BRG' => 'SUKRO OVEN 25GR RASA BAWANG',
                'JUMLAH' => 1.0,
            ]);

        $rowDecoder->shouldReceive('decode')
            ->once()
            ->with($schema, 'row-2')
            ->andReturn([
                'F_JUAL' => '01-260501/00018',
                'KODE_BRG' => '1370360',
                'NAMA_BRG' => 'TEH BANDULAN 160ML MELATI',
                'JUMLAH' => 1.0,
            ]);

        $rowDecoder->shouldReceive('decode')
            ->once()
            ->with($schema, 'row-3')
            ->andReturn([
                'F_JUAL' => '02-260501/00019',
                'KODE_BRG' => 'OTHER',
                'NAMA_BRG' => 'OTHER PRODUCT',
                'JUMLAH' => 1.0,
            ]);

        $result = app(AminmartTransactionFinder::class)
            ->findByTransactionId('00018');

        $this->assertSame(1, $result['transaction_count']);
        $this->assertCount(1, $result['transactions']);
        $this->assertSame(
            '01-260501/00018',
            $result['transactions'][0]['transaction_number']
        );
        $this->assertSame(2, $result['transactions'][0]['item_count']);
        $this->assertSame(
            ['0810357', '1370360'],
            array_column($result['transactions'][0]['items'], 'KODE_BRG')
        );
    }

    public function test_it_keeps_different_full_transaction_numbers_separate(): void
    {
        $schema = [
            'table' => 'djual',
            'column_count' => 1,
            'columns' => [],
        ];

        $definitionReader = $this->mock(MyisamFrmDefinitionReader::class);
        $definitionReader->shouldReceive('read')
            ->once()
            ->with('djual')
            ->andReturn($schema);

        $recordReader = $this->mock(MyisamDynamicRecordReader::class);
        $recordReader->shouldReceive('scan')
            ->once()
            ->with('djual')
            ->andReturn($this->records([
                'row-1',
                'row-2',
            ]));

        $rowDecoder = $this->mock(MyisamPackedRowDecoder::class);
        $rowDecoder->shouldReceive('decode')
            ->once()
            ->with($schema, 'row-1')
            ->andReturn(['F_JUAL' => '01-260501/00018']);

        $rowDecoder->shouldReceive('decode')
            ->once()
            ->with($schema, 'row-2')
            ->andReturn(['F_JUAL' => '02-260502/00018']);

        $result = app(AminmartTransactionFinder::class)
            ->findByTransactionId('00018');

        $this->assertSame(2, $result['transaction_count']);
        $this->assertSame(
            ['01-260501/00018', '02-260502/00018'],
            array_column($result['transactions'], 'transaction_number')
        );
    }

    public function test_it_rejects_a_non_numeric_transaction_id(): void
    {
        $this->expectException(InvalidArgumentException::class);

        app(AminmartTransactionFinder::class)
            ->findByTransactionId('18/2026');
    }

    private function records(array $payloads): \Generator
    {
        foreach ($payloads as $index => $payload) {
            yield [
                'offset' => $index,
                'block_type' => 3,
                'record_length' => strlen($payload),
                'payload' => $payload,
            ];
        }
    }
}
