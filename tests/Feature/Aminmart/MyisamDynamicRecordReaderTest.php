<?php

namespace Tests\Feature\Aminmart;

use App\Services\Aminmart\MyisamDynamicRecordReader;
use RuntimeException;
use Tests\TestCase;

class MyisamDynamicRecordReaderTest extends TestCase
{
    private string $temporaryDirectory;

    protected function setUp(): void
    {
        parent::setUp();

        $this->temporaryDirectory = sys_get_temp_dir()
            . DIRECTORY_SEPARATOR
            . 'aminmart-dynamic-'
            . uniqid('', true);

        mkdir($this->temporaryDirectory, 0777, true);

        config([
            'aminmart.database_path' => $this->temporaryDirectory,
            'aminmart.tables' => ['djual'],
            'aminmart.extensions' => [
                'definition' => '.frm',
                'data' => '.MYD',
                'index' => '.MYI',
            ],
        ]);
    }

    protected function tearDown(): void
    {
        foreach (glob($this->temporaryDirectory . DIRECTORY_SEPARATOR . '*') ?: [] as $file) {
            if (is_file($file)) {
                unlink($file);
            }
        }

        if (is_dir($this->temporaryDirectory)) {
            rmdir($this->temporaryDirectory);
        }

        parent::tearDown();
    }

    public function test_it_reads_consecutive_single_block_dynamic_records(): void
    {
        $firstPayload = 'first-record';
        $secondPayload = 'second-record';

        $data = $this->buildBlockTypeThree($firstPayload, 2)
            . $this->buildBlockTypeThree($secondPayload);

        $this->createMyisamFiles($data);

        $records = iterator_to_array(
            app(MyisamDynamicRecordReader::class)->scan('djual'),
            false
        );

        $this->assertCount(2, $records);
        $this->assertSame(0, $records[0]['offset']);
        $this->assertSame(3, $records[0]['block_type']);
        $this->assertSame(strlen($firstPayload), $records[0]['record_length']);
        $this->assertSame($firstPayload, $records[0]['payload']);
        $this->assertSame(4 + strlen($firstPayload) + 2, $records[1]['offset']);
        $this->assertSame($secondPayload, $records[1]['payload']);
    }

    public function test_it_reads_a_record_at_a_known_physical_offset(): void
    {
        $firstPayload = 'first-record';
        $secondPayload = 'indexed-record';

        $data = $this->buildBlockTypeThree($firstPayload)
            . $this->buildBlockTypeThree($secondPayload);

        $this->createMyisamFiles($data);

        $record = app(MyisamDynamicRecordReader::class)
            ->readAtOffset('djual', 4 + strlen($firstPayload));

        $this->assertSame(4 + strlen($firstPayload), $record['offset']);
        $this->assertSame(3, $record['block_type']);
        $this->assertSame(strlen($secondPayload), $record['record_length']);
        $this->assertSame($secondPayload, $record['payload']);
    }

    public function test_it_rejects_fragmented_dynamic_record_blocks(): void
    {
        $this->createMyisamFiles(chr(5) . "\x00\x10" . "\x00\x10" . str_repeat("\x00", 10));

        $this->expectException(RuntimeException::class);

        iterator_to_array(
            app(MyisamDynamicRecordReader::class)->scan('djual'),
            false
        );
    }

    public function test_it_rejects_a_truncated_dynamic_record(): void
    {
        $data = chr(3) . pack('n', 20) . chr(0) . 'short';

        $this->createMyisamFiles($data);

        $this->expectException(RuntimeException::class);

        iterator_to_array(
            app(MyisamDynamicRecordReader::class)->scan('djual'),
            false
        );
    }

    private function buildBlockTypeThree(
        string $payload,
        int $unusedLength = 0
    ): string {
        return chr(3)
            . pack('n', strlen($payload))
            . chr($unusedLength)
            . $payload
            . str_repeat("\x00", $unusedLength);
    }

    private function createMyisamFiles(string $data): void
    {
        file_put_contents($this->temporaryDirectory . '/djual.frm', 'definition');
        file_put_contents($this->temporaryDirectory . '/djual.MYD', $data);
        file_put_contents($this->temporaryDirectory . '/djual.MYI', 'index-data');
    }
}
