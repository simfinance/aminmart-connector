<?php

namespace Tests\Feature\Aminmart;

use App\Services\Aminmart\MyisamFileReader;
use InvalidArgumentException;
use RuntimeException;
use Tests\TestCase;

class MyisamFileReaderTest extends TestCase
{
    private string $temporaryDirectory;

    protected function setUp(): void
    {
        parent::setUp();

        $this->temporaryDirectory = sys_get_temp_dir()
            . DIRECTORY_SEPARATOR
            . 'aminmart-connector-'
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

    public function test_it_inspects_allowed_myisam_table_files(): void
    {
        file_put_contents($this->temporaryDirectory . '/djual.frm', 'definition');
        file_put_contents($this->temporaryDirectory . '/djual.MYD', 'transaction-data');
        file_put_contents($this->temporaryDirectory . '/djual.MYI', 'index-data');

        $result = app(MyisamFileReader::class)->inspect('djual');

        $this->assertSame('djual', $result['table']);
        $this->assertSame(strlen('transaction-data'), $result['files']['data']['size']);
        $this->assertFileExists($result['files']['definition']['path']);
        $this->assertFileExists($result['files']['data']['path']);
        $this->assertFileExists($result['files']['index']['path']);
    }

    public function test_it_opens_the_data_file_in_read_only_binary_mode(): void
    {
        $expectedContent = 'transaction-data';

        file_put_contents($this->temporaryDirectory . '/djual.frm', 'definition');
        file_put_contents($this->temporaryDirectory . '/djual.MYD', $expectedContent);
        file_put_contents($this->temporaryDirectory . '/djual.MYI', 'index-data');

        $stream = app(MyisamFileReader::class)->openDataFile('djual');

        try {
            $this->assertSame($expectedContent, stream_get_contents($stream));
        } finally {
            fclose($stream);
        }

        $this->assertSame(
            $expectedContent,
            file_get_contents($this->temporaryDirectory . '/djual.MYD')
        );
    }

    public function test_it_rejects_tables_that_are_not_allowlisted(): void
    {
        $this->expectException(InvalidArgumentException::class);

        app(MyisamFileReader::class)->inspect('../outside');
    }

    public function test_it_rejects_a_missing_myisam_file(): void
    {
        file_put_contents($this->temporaryDirectory . '/djual.frm', 'definition');
        file_put_contents($this->temporaryDirectory . '/djual.MYD', 'transaction-data');

        $this->expectException(RuntimeException::class);

        app(MyisamFileReader::class)->inspect('djual');
    }
}
