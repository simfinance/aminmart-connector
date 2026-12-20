<?php

namespace Tests\Feature\Aminmart;

use App\Services\Aminmart\AminmartTransactionIndex;
use App\Services\Aminmart\MyisamDynamicRecordReader;
use App\Services\Aminmart\MyisamFileReader;
use App\Services\Aminmart\MyisamPackedRowDecoder;
use Illuminate\Support\Facades\File;
use Tests\TestCase;

class AminmartTransactionIndexTest extends TestCase
{
    private string $temporaryDirectory;

    protected function setUp(): void
    {
        parent::setUp();

        $this->temporaryDirectory = sys_get_temp_dir()
            . DIRECTORY_SEPARATOR
            . 'aminmart-index-'
            . uniqid('', true);

        $sourceDirectory = $this->temporaryDirectory
            . DIRECTORY_SEPARATOR
            . 'source';

        mkdir($sourceDirectory, 0777, true);
        file_put_contents($sourceDirectory . '/djual.MYD', 'stable-source');

        config([
            'aminmart.index_path' => $this->temporaryDirectory
                . DIRECTORY_SEPARATOR
                . 'indexes',
        ]);
    }

    protected function tearDown(): void
    {
        File::deleteDirectory($this->temporaryDirectory);

        parent::tearDown();
    }

    public function test_it_builds_and_reuses_a_bucketed_index(): void
    {
        $sourceDirectory = $this->temporaryDirectory
            . DIRECTORY_SEPARATOR
            . 'source';

        $dataPath = $sourceDirectory . '/djual.MYD';
        $schema = [
            'table' => 'djual',
            'column_count' => 1,
            'columns' => [
                [
                    'name' => 'F_JUAL',
                    'type' => 'VARCHAR',
                    'bytes_in_column' => 40,
                    'record_position' => 1,
                ],
            ],
        ];

        $fileReader = $this->mock(MyisamFileReader::class);
        $fileReader->shouldReceive('inspect')
            ->twice()
            ->with('djual')
            ->andReturn([
                'table' => 'djual',
                'directory' => $sourceDirectory,
                'files' => [
                    'data' => [
                        'path' => $dataPath,
                        'size' => filesize($dataPath),
                    ],
                ],
            ]);

        $recordReader = $this->mock(MyisamDynamicRecordReader::class);
        $recordReader->shouldReceive('scan')
            ->once()
            ->with('djual')
            ->andReturn($this->records([
                [
                    'offset' => 128,
                    'payload' => 'row-1',
                ],
                [
                    'offset' => 256,
                    'payload' => 'row-2',
                ],
            ]));

        $rowDecoder = $this->mock(MyisamPackedRowDecoder::class);
        $rowDecoder->shouldReceive('decode')
            ->once()
            ->with($schema, 'row-1')
            ->andReturn(['F_JUAL' => '01-260501/00018']);

        $rowDecoder->shouldReceive('decode')
            ->once()
            ->with($schema, 'row-2')
            ->andReturn(['F_JUAL' => '02-260502/00019']);

        $index = app(AminmartTransactionIndex::class);

        $firstResult = $index->findOffsets('djual', $schema, '00018', '260501');
        $secondResult = $index->findOffsets('djual', $schema, '00018', '260501');

        $this->assertSame(
            ['01-260501/00018' => [128]],
            $firstResult
        );

        $this->assertSame($firstResult, $secondResult);
    }

    private function records(array $records): \Generator
    {
        foreach ($records as $record) {
            yield [
                'offset' => $record['offset'],
                'block_type' => 3,
                'record_length' => strlen($record['payload']),
                'payload' => $record['payload'],
            ];
        }
    }
}
