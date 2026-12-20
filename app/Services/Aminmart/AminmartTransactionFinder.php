<?php

namespace App\Services\Aminmart;

use DateTimeImmutable;
use InvalidArgumentException;

class AminmartTransactionFinder
{
    public function __construct(
        private readonly MyisamFrmDefinitionReader $definitionReader,
        private readonly MyisamDynamicRecordReader $recordReader,
        private readonly MyisamPackedRowDecoder $rowDecoder,
        private readonly AminmartTransactionIndex $transactionIndex
    ) {
    }

    /**
     * Find transaction rows by transaction date and numeric F_JUAL suffix.
     *
     * The transaction date is matched against the YYMMDD segment embedded
     * in the POS F_JUAL value.
     *
     * @return array{
     *     transaction_count: int,
     *     transactions: array<int, array{
     *         transaction_number: string,
     *         item_count: int,
     *         items: array<int, array<string, string|int|float>>
     *     }>
     * }
     */
    public function findByTransactionId(
        string $transactionId,
        string $transactionDate
    ): array {
        $transactionId = trim($transactionId);
        $transactionDate = trim($transactionDate);

        if (
            $transactionId === ''
            || preg_match('/^[0-9]{1,20}$/D', $transactionId) !== 1
        ) {
            throw new InvalidArgumentException(
                'Transaction ID must contain between 1 and 20 digits.'
            );
        }

        $date = DateTimeImmutable::createFromFormat(
            '!Y-m-d',
            $transactionDate
        );

        $dateErrors = DateTimeImmutable::getLastErrors();

        if (
            $date === false
            || (
                $dateErrors !== false
                && (
                    $dateErrors['warning_count'] > 0
                    || $dateErrors['error_count'] > 0
                )
            )
            || $date->format('Y-m-d') !== $transactionDate
        ) {
            throw new InvalidArgumentException(
                'Transaction date must use the YYYY-MM-DD format and be a valid date.'
            );
        }

        $schema = $this->definitionReader->read('djual');
        $offsetsByTransaction = $this->transactionIndex->findOffsets(
            'djual',
            $schema,
            $transactionId,
            $date->format('ymd')
        );

        $transactions = [];

        foreach ($offsetsByTransaction as $transactionNumber => $offsets) {
            $items = [];

            foreach ($offsets as $offset) {
                $record = $this->recordReader->readAtOffset(
                    'djual',
                    $offset
                );

                $items[] = $this->rowDecoder->decode(
                    $schema,
                    $record['payload']
                );
            }

            $transactions[] = [
                'transaction_number' => $transactionNumber,
                'item_count' => count($items),
                'items' => $items,
            ];
        }

        return [
            'transaction_count' => count($transactions),
            'transactions' => $transactions,
        ];
    }
}
