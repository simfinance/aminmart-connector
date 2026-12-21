<?php

namespace Tests\Feature\Aminmart;

use App\Services\Aminmart\AminmartTransactionFinder;
use Tests\TestCase;

class AminmartCashlessTransactionApiTest extends TestCase
{
    public function test_it_returns_cashless_transaction_rows_for_the_requested_machine(): void
    {
        $finder = $this->mock(AminmartTransactionFinder::class);

        $finder->shouldReceive('findByTransactionId')
            ->once()
            ->with('00019', '2026-05-01')
            ->andReturn([
                'transaction_count' => 2,
                'transactions' => [
                    [
                        'transaction_number' => '01-260501/00019',
                        'item_count' => 1,
                        'items' => [
                            [
                                'F_JUAL' => '01-260501/00019',
                                'KODE_BRG' => '0810357',
                                'JUMLAH' => 2.0,
                                'HRG_JUAL' => 2000,
                            ],
                        ],
                    ],
                    [
                        'transaction_number' => '02-260501/00019',
                        'item_count' => 1,
                        'items' => [
                            [
                                'F_JUAL' => '02-260501/00019',
                                'KODE_BRG' => '1370360',
                                'JUMLAH' => 1.0,
                            ],
                        ],
                    ],
                ],
            ]);

        $response = $this->call(
            'POST',
            '/api/transaksi-cashless',
            [],
            [],
            [],
            [
                'CONTENT_TYPE' => 'text/plain',
                'HTTP_ACCEPT' => 'application/json',
            ],
            'TRANSAKSI CASHLESS|{"trx_id":"00019","tanggal":"2026-05-01","unit_id":"005","kasir_id":"S01","mesin_id":"01"}'
        );

        $response
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('request.unit_id', '005')
            ->assertJsonPath('request.kasir_id', 'S01')
            ->assertJsonPath('data.transaction_count', 1)
            ->assertJsonPath('data.total_transaksi', 4000)
            ->assertJsonPath(
                'data.transactions.0.transaction_number',
                '01-260501/00019'
            )
            ->assertJsonPath(
                'data.transactions.0.items.0.JUMLAH',
                2
            );
    }

    public function test_it_rejects_a_request_with_a_missing_parameter(): void
    {
        $response = $this->call(
            'POST',
            '/api/transaksi-cashless',
            [],
            [],
            [],
            [
                'CONTENT_TYPE' => 'text/plain',
                'HTTP_ACCEPT' => 'application/json',
            ],
            'TRANSAKSI CASHLESS|{"trx_id":"00019","tanggal":"2026-05-01","unit_id":"005","kasir_id":"S01"}'
        );

        $response
            ->assertUnprocessable()
            ->assertJsonPath('success', false);
    }

    public function test_it_returns_not_found_when_the_requested_machine_does_not_match(): void
    {
        $finder = $this->mock(AminmartTransactionFinder::class);

        $finder->shouldReceive('findByTransactionId')
            ->once()
            ->with('00019', '2026-05-01')
            ->andReturn([
                'transaction_count' => 1,
                'transactions' => [
                    [
                        'transaction_number' => '02-260501/00019',
                        'item_count' => 1,
                        'items' => [],
                    ],
                ],
            ]);

        $response = $this->call(
            'POST',
            '/api/transaksi-cashless',
            [],
            [],
            [],
            [
                'CONTENT_TYPE' => 'text/plain',
                'HTTP_ACCEPT' => 'application/json',
            ],
            'TRANSAKSI CASHLESS|{"trx_id":"00019","tanggal":"2026-05-01","unit_id":"005","kasir_id":"S01","mesin_id":"01"}'
        );

        $response
            ->assertNotFound()
            ->assertJsonPath('success', false)
            ->assertJsonPath('data.transaction_count', 0);
    }
}
