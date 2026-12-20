<?php

namespace App\Services\Aminmart;

use InvalidArgumentException;

class AminmartTransactionFinder
{
    public function __construct(
        private readonly MyisamFrmDefinitionReader $definitionReader,
        private readonly MyisamDynamicRecordReader $recordReader,
        private readonly MyisamPackedRowDecoder $rowDecoder
    ) {
    }

    /**
     * Find transaction rows by the numeric suffix of the POS F_JUAL value.
     *
     * A transaction number may occur in more than one full F_JUAL value.
     * Results are therefore grouped by the complete POS transaction number
     * instead of silently merging potentially different transactions.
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
    public function findByTransactionId(string $transactionId): array
    {
        $transactionId = trim($transactionId);

        if (
            $transactionId === ''
            || preg_match('/^[0-9]{1,20}$/D', $transactionId) !== 1
        ) {
            throw new InvalidArgumentException(
                'Transaction ID must contain between 1 and 20 digits.'
            );
        }

        $schema = $this->definitionReader->read('djual');
        $groupedRows = [];
        $suffix = '/' . $transactionId;

        foreach ($this->recordReader->scan('djual') as $record) {
            $row = $this->rowDecoder->decode(
                $schema,
                $record['payload']
            );

            $posTransactionNumber = $row['F_JUAL'] ?? null;

            if (
                ! is_string($posTransactionNumber)
                || ! str_ends_with($posTransactionNumber, $suffix)
            ) {
                continue;
            }

            $groupedRows[$posTransactionNumber][] = $row;
        }

        $transactions = [];

        foreach ($groupedRows as $transactionNumber => $items) {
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
