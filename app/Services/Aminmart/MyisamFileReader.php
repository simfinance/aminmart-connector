<?php

namespace App\Services\Aminmart;

use InvalidArgumentException;
use RuntimeException;

class MyisamFileReader
{
    /**
     * Inspect the files belonging to an allowed MyISAM table.
     *
     * This method only checks file metadata. It does not modify source files.
     *
     * @return array{
     *     table: string,
     *     directory: string,
     *     files: array<string, array{path: string, size: int}>
     * }
     */
    public function inspect(string $table): array
    {
        $table = strtolower(trim($table));

        $allowedTables = config('aminmart.tables', []);

        if (! in_array($table, $allowedTables, true)) {
            throw new InvalidArgumentException(
                "Table [{$table}] is not allowed."
            );
        }

        $configuredDirectory = config('aminmart.database_path');

        if (! is_string($configuredDirectory) || trim($configuredDirectory) === '') {
            throw new RuntimeException(
                'The Aminmart database directory is not configured.'
            );
        }

        $directory = realpath($configuredDirectory);

        if ($directory === false || ! is_dir($directory) || ! is_readable($directory)) {
            throw new RuntimeException(
                'The configured Aminmart database directory does not exist or is not readable.'
            );
        }

        $extensions = config('aminmart.extensions', []);

        $files = [];

        foreach ($extensions as $type => $extension) {
            $fileName = $table . $extension;
            $filePath = $directory . DIRECTORY_SEPARATOR . $fileName;
            $resolvedPath = realpath($filePath);

            if (
                $resolvedPath === false
                || dirname($resolvedPath) !== $directory
                || ! is_file($resolvedPath)
                || ! is_readable($resolvedPath)
            ) {
                throw new RuntimeException(
                    "MyISAM file [{$fileName}] does not exist or is not readable."
                );
            }

            $size = filesize($resolvedPath);

            if ($size === false) {
                throw new RuntimeException(
                    "Unable to read the size of MyISAM file [{$fileName}]."
                );
            }

            $files[$type] = [
                'path' => $resolvedPath,
                'size' => $size,
            ];
        }

        return [
            'table' => $table,
            'directory' => $directory,
            'files' => $files,
        ];
    }

    /**
     * Open a MyISAM data file in read-only binary mode.
     *
     * The caller is responsible for closing the returned stream.
     *
     * @return resource
     */
    public function openDataFile(string $table)
    {
        $inspection = $this->inspect($table);
        $path = $inspection['files']['data']['path'];

        $stream = fopen($path, 'rb');

        if ($stream === false) {
            throw new RuntimeException(
                "Unable to open MyISAM data file for table [{$table}]."
            );
        }

        return $stream;
    }
}
