<?php

namespace App\Services\Aminmart;

use RuntimeException;
use Throwable;

class AminmartTransactionIndex
{
    private const INDEX_VERSION = 1;

    private const BUCKET_COUNT = 256;

    public function __construct(
        private readonly MyisamFileReader $fileReader,
        private readonly MyisamDynamicRecordReader $recordReader,
        private readonly MyisamPackedRowDecoder $rowDecoder
    ) {
    }

    /**
     * @param array<string, mixed> $schema
     * @return array<string, array<int, int>>
     */
    public function findOffsets(
        string $table,
        array $schema,
        string $transactionId,
        string $transactionDate
    ): array {
        $indexDirectory = $this->ensureIndex($table, $schema);
        $bucketPath = $indexDirectory
            . DIRECTORY_SEPARATOR
            . $this->getBucketFileName($this->getBucketNumber($transactionId));

        if (! is_file($bucketPath)) {
            throw new RuntimeException(
                'The Aminmart transaction index is incomplete.'
            );
        }

        $stream = fopen($bucketPath, 'rb');

        if ($stream === false) {
            throw new RuntimeException(
                'Unable to open the Aminmart transaction index bucket.'
            );
        }

        $matches = [];
        $suffix = '/' . $transactionId;

        try {
            while (($line = fgets($stream)) !== false) {
                $entry = json_decode($line, true);

                if (
                    ! is_array($entry)
                    || ! isset($entry[0], $entry[1])
                    || ! is_string($entry[0])
                    || ! is_int($entry[1])
                ) {
                    throw new RuntimeException(
                        'The Aminmart transaction index contains an invalid entry.'
                    );
                }

                if (! str_ends_with($entry[0], $suffix)) {
                    continue;
                }

                if (
                    preg_match(
                        '/-([0-9]{6})\\/[0-9]+$/D',
                        $entry[0],
                        $dateMatches
                    ) !== 1
                    || $dateMatches[1] !== $transactionDate
                ) {
                    continue;
                }

                $matches[$entry[0]][] = $entry[1];
            }
        } finally {
            fclose($stream);
        }

        return $matches;
    }

    /**
     * @param array<string, mixed> $schema
     */
    private function ensureIndex(string $table, array $schema): string
    {
        $inspection = $this->fileReader->inspect($table);
        $dataPath = $inspection['files']['data']['path'];
        $sourceFingerprint = $this->getSourceFingerprint($dataPath, $schema);

        $rootPath = config(
            'aminmart.index_path',
            storage_path('app/aminmart/indexes')
        );

        if (! is_string($rootPath) || trim($rootPath) === '') {
            throw new RuntimeException(
                'The Aminmart index directory is not configured.'
            );
        }

        if (
            ! is_dir($rootPath)
            && ! mkdir($rootPath, 0775, true)
            && ! is_dir($rootPath)
        ) {
            throw new RuntimeException(
                'Unable to create the Aminmart index directory.'
            );
        }

        $resolvedRoot = realpath($rootPath);

        if ($resolvedRoot === false) {
            throw new RuntimeException(
                'Unable to resolve the Aminmart index directory.'
            );
        }

        $sourceDirectory = $inspection['directory'];
        $sourcePrefix = rtrim($sourceDirectory, DIRECTORY_SEPARATOR)
            . DIRECTORY_SEPARATOR;

        if (
            $resolvedRoot === $sourceDirectory
            || str_starts_with($resolvedRoot . DIRECTORY_SEPARATOR, $sourcePrefix)
        ) {
            throw new RuntimeException(
                'The Aminmart index directory must be outside the POS source directory.'
            );
        }

        $lockPath = $resolvedRoot
            . DIRECTORY_SEPARATOR
            . $table . '.lock';

        $lockStream = fopen($lockPath, 'c');

        if ($lockStream === false || ! flock($lockStream, LOCK_EX)) {
            if (is_resource($lockStream)) {
                fclose($lockStream);
            }

            throw new RuntimeException(
                'Unable to lock the Aminmart transaction index for building.'
            );
        }

        try {
            clearstatcache(true, $dataPath);
            $sourceFingerprint = $this->getSourceFingerprint($dataPath, $schema);
            $fingerprintHash = hash('sha256', $sourceFingerprint);
            $finalDirectory = $resolvedRoot
                . DIRECTORY_SEPARATOR
                . $table . '-' . $fingerprintHash;

            if ($this->isValidIndex($finalDirectory, $sourceFingerprint)) {
                return $finalDirectory;
            }

            $this->removeDirectory($finalDirectory);

            $temporaryDirectory = $resolvedRoot
                . DIRECTORY_SEPARATOR
                . '.tmp-' . bin2hex(random_bytes(8));

            if (! mkdir($temporaryDirectory, 0775, true)) {
                throw new RuntimeException(
                    'Unable to create a temporary Aminmart index directory.'
                );
            }

            try {
                $this->buildIndex(
                    $table,
                    $schema,
                    $dataPath,
                    $sourceFingerprint,
                    $temporaryDirectory
                );

                if (! rename($temporaryDirectory, $finalDirectory)) {
                    throw new RuntimeException(
                        'Unable to publish the completed Aminmart transaction index.'
                    );
                }
            } catch (Throwable $exception) {
                $this->removeDirectory($temporaryDirectory);

                throw $exception;
            }

            return $finalDirectory;
        } finally {
            flock($lockStream, LOCK_UN);
            fclose($lockStream);
        }
    }

    /**
     * @param array<string, mixed> $schema
     */
    private function buildIndex(
        string $table,
        array $schema,
        string $dataPath,
        string $initialFingerprint,
        string $temporaryDirectory
    ): void {
        $streams = [];

        try {
            for ($bucket = 0; $bucket < self::BUCKET_COUNT; $bucket++) {
                $bucketPath = $temporaryDirectory
                    . DIRECTORY_SEPARATOR
                    . $this->getBucketFileName($bucket);

                $stream = fopen($bucketPath, 'wb');

                if ($stream === false) {
                    throw new RuntimeException(
                        'Unable to create an Aminmart transaction index bucket.'
                    );
                }

                $streams[$bucket] = $stream;
            }

            foreach ($this->recordReader->scan($table) as $record) {
                $row = $this->rowDecoder->decode(
                    $schema,
                    $record['payload']
                );

                $transactionNumber = $row['F_JUAL'] ?? null;

                if (! is_string($transactionNumber)) {
                    continue;
                }

                $separatorPosition = strrpos($transactionNumber, '/');

                if ($separatorPosition === false) {
                    continue;
                }

                $transactionId = substr(
                    $transactionNumber,
                    $separatorPosition + 1
                );

                if (
                    preg_match('/^[0-9]{1,20}$/D', $transactionId) !== 1
                ) {
                    continue;
                }

                $bucket = $this->getBucketNumber($transactionId);
                $line = json_encode(
                    [$transactionNumber, $record['offset']],
                    JSON_THROW_ON_ERROR
                ) . PHP_EOL;

                if (fwrite($streams[$bucket], $line) !== strlen($line)) {
                    throw new RuntimeException(
                        'Unable to write a complete Aminmart transaction index entry.'
                    );
                }
            }

            foreach ($streams as $stream) {
                if (! fflush($stream)) {
                    throw new RuntimeException(
                        'Unable to flush an Aminmart transaction index bucket.'
                    );
                }
            }
        } finally {
            foreach ($streams as $stream) {
                if (is_resource($stream)) {
                    fclose($stream);
                }
            }
        }

        clearstatcache(true, $dataPath);
        $currentFingerprint = $this->getSourceFingerprint($dataPath, $schema);

        if (! hash_equals($initialFingerprint, $currentFingerprint)) {
            throw new RuntimeException(
                'The POS source file changed while the transaction index was being built. '
                . 'No index was published; build it from a stable offline copy.'
            );
        }

        $manifest = [
            'version' => self::INDEX_VERSION,
            'table' => $table,
            'source_fingerprint' => $initialFingerprint,
            'bucket_count' => self::BUCKET_COUNT,
            'created_at' => date(DATE_ATOM),
        ];

        $manifestContent = json_encode(
            $manifest,
            JSON_PRETTY_PRINT | JSON_THROW_ON_ERROR
        );

        $manifestPath = $temporaryDirectory
            . DIRECTORY_SEPARATOR
            . 'manifest.json';

        if (file_put_contents($manifestPath, $manifestContent) === false) {
            throw new RuntimeException(
                'Unable to write the Aminmart transaction index manifest.'
            );
        }
    }

    private function isValidIndex(
        string $directory,
        string $sourceFingerprint
    ): bool {
        $manifestPath = $directory
            . DIRECTORY_SEPARATOR
            . 'manifest.json';

        if (! is_file($manifestPath)) {
            return false;
        }

        $manifestContent = file_get_contents($manifestPath);

        if ($manifestContent === false) {
            return false;
        }

        $manifest = json_decode($manifestContent, true);

        if (
            ! is_array($manifest)
            || ($manifest['version'] ?? null) !== self::INDEX_VERSION
            || ($manifest['bucket_count'] ?? null) !== self::BUCKET_COUNT
            || ! is_string($manifest['source_fingerprint'] ?? null)
            || ! hash_equals($sourceFingerprint, $manifest['source_fingerprint'])
        ) {
            return false;
        }

        for ($bucket = 0; $bucket < self::BUCKET_COUNT; $bucket++) {
            if (
                ! is_file(
                    $directory
                    . DIRECTORY_SEPARATOR
                    . $this->getBucketFileName($bucket)
                )
            ) {
                return false;
            }
        }

        return true;
    }

    /**
     * @param array<string, mixed> $schema
     */
    private function getSourceFingerprint(
        string $dataPath,
        array $schema
    ): string {
        clearstatcache(true, $dataPath);
        $metadata = stat($dataPath);

        if ($metadata === false) {
            throw new RuntimeException(
                'Unable to read POS source file metadata.'
            );
        }

        return json_encode(
            [
                'path' => $dataPath,
                'size' => $metadata['size'],
                'mtime' => $metadata['mtime'],
                'ctime' => $metadata['ctime'],
                'inode' => $metadata['ino'],
                'device' => $metadata['dev'],
                'schema' => hash(
                    'sha256',
                    json_encode($schema, JSON_THROW_ON_ERROR)
                ),
            ],
            JSON_THROW_ON_ERROR
        );
    }

    private function getBucketNumber(string $transactionId): int
    {
        return hexdec(substr(hash('sha256', $transactionId), 0, 2));
    }

    private function getBucketFileName(int $bucket): string
    {
        return sprintf('bucket-%03d.jsonl', $bucket);
    }

    private function removeDirectory(string $directory): void
    {
        if (is_link($directory)) {
            unlink($directory);

            return;
        }

        if (! is_dir($directory)) {
            return;
        }

        $items = scandir($directory);

        if ($items === false) {
            throw new RuntimeException(
                'Unable to inspect an incomplete Aminmart index directory.'
            );
        }

        foreach ($items as $item) {
            if ($item === '.' || $item === '..') {
                continue;
            }

            $path = $directory . DIRECTORY_SEPARATOR . $item;

            if (is_dir($path) && ! is_link($path)) {
                $this->removeDirectory($path);

                continue;
            }

            if (! unlink($path)) {
                throw new RuntimeException(
                    'Unable to remove an incomplete Aminmart index file.'
                );
            }
        }

        if (! rmdir($directory)) {
            throw new RuntimeException(
                'Unable to remove an incomplete Aminmart index directory.'
            );
        }
    }
}
