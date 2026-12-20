<?php

namespace App\Services\Aminmart;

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
     * Find transaction rows by the numeric suffix of the POS F_JUAL value.
     *
     * The first lookup builds a sidecar index from a sequential read. Later
     * lookups read one index bucket and seek directly to matching data rows.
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
        $offsetsByTransaction = $this->transactionIndex->findOffsets(
            'djual',
            $schema,
            $transactionId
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
