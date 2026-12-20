<?php

namespace Tests\Feature\Aminmart;

use App\Services\Aminmart\MyisamFrmDefinitionReader;
use RuntimeException;
use Tests\TestCase;

class MyisamFrmDefinitionReaderTest extends TestCase
{
    private string $temporaryDirectory;

    protected function setUp(): void
    {
        parent::setUp();

        $this->temporaryDirectory = sys_get_temp_dir()
            . DIRECTORY_SEPARATOR
            . 'aminmart-frm-'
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

    public function test_it_reads_column_metadata_from_a_myisam_frm_definition(): void
    {
        $this->createMyisamFiles($this->buildFrmFixture());

        $schema = app(MyisamFrmDefinitionReader::class)->read('djual');

        $this->assertSame('MyISAM', $schema['engine']);
        $this->assertSame(10, $schema['frm_version']);
        $this->assertSame(50051, $schema['mysql_version_id']);
        $this->assertSame(2130, $schema['record_length']);
        $this->assertSame(1, $schema['column_count']);
        $this->assertSame('JUMLAH', $schema['columns'][0]['name']);
        $this->assertSame('DOUBLE', $schema['columns'][0]['type']);
        $this->assertSame(15, $schema['columns'][0]['bytes_in_column']);
        $this->assertSame(279, $schema['columns'][0]['record_position']);
    }

    public function test_it_rejects_an_invalid_frm_signature(): void
    {
        $definition = $this->buildFrmFixture();
        $definition[0] = "\\x00";

        $this->createMyisamFiles($definition);

        $this->expectException(RuntimeException::class);

        app(MyisamFrmDefinitionReader::class)->read('djual');
    }

    public function test_it_rejects_a_non_myisam_definition(): void
    {
        $definition = $this->buildFrmFixture();
        $definition[3] = "\\x0C";

        $this->createMyisamFiles($definition);

        $this->expectException(RuntimeException::class);

        app(MyisamFrmDefinitionReader::class)->read('djual');
    }

    private function createMyisamFiles(string $definition): void
    {
        file_put_contents($this->temporaryDirectory . '/djual.frm', $definition);
        file_put_contents($this->temporaryDirectory . '/djual.MYD', '');
        file_put_contents($this->temporaryDirectory . '/djual.MYI', '');
    }

    private function buildFrmFixture(): string
    {
        $definition = str_repeat("\\x00", 9000);

        $definition[0] = "\\xFE";
        $definition[1] = "\\x01";
        $definition[2] = chr(10);
        $definition[3] = chr(9);

        $this->writeUInt16($definition, 6, 4096);
        $this->writeUInt16($definition, 14, 0);
        $this->writeUInt16($definition, 16, 2130);
        $this->writeUInt16($definition, 28, 0);

        $metadataOffset = 8450;

        $this->writeUInt16($definition, $metadataOffset, 1);

        $screenMetadataOffset = $metadataOffset + 26 + 7;
        $definition[$screenMetadataOffset] = chr(1);

        $columnNameOffset = $screenMetadataOffset + 1 + 46;

        $definition[$columnNameOffset] = chr(7);
        $definition = substr_replace(
            $definition,
            'JUMLAH',
            $columnNameOffset + 1,
            6
        );

        $descriptorOffset = $columnNameOffset + 1 + 6 + 1;
        $descriptor = str_repeat("\\x00", 17);

        $descriptor[2] = chr(15);
        $descriptor[3] = chr(15);
        $descriptor[5] = chr(0x17);
        $descriptor[6] = chr(0x01);
        $descriptor[13] = chr(5);
        $descriptor[14] = chr(63);

        $definition = substr_replace(
            $definition,
            $descriptor,
            $descriptorOffset,
            17
        );

        $this->writeUInt32($definition, 51, 50051);

        return $definition;
    }

    private function writeUInt16(
        string &$data,
        int $offset,
        int $value
    ): void {
        $data = substr_replace($data, pack('v', $value), $offset, 2);
    }

    private function writeUInt32(
        string &$data,
        int $offset,
        int $value
    ): void {
        $data = substr_replace($data, pack('V', $value), $offset, 4);
    }
}
