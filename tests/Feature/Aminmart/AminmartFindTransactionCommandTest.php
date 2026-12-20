<?php

namespace Tests\Feature\Aminmart;

use App\Services\Aminmart\AminmartTransactionFinder;
use Tests\TestCase;

class AminmartFindTransactionCommandTest extends TestCase
{
    public function test_it_outputs_the_transaction_lookup_result_as_json(): void
    {
        $finder = $this->mock(AminmartTransactionFinder::class);

        $finder->shouldReceive('findByTransactionId')
            ->once()
            ->with('00018', '2026-05-01')
            ->andReturn([
                'transaction_count' => 1,
                'transactions' => [
                    [
                        'transaction_number' => '01-260501/00018',
                        'item_count' => 1,
                        'items' => [
                            [
                                'F_JUAL' => '01-260501/00018',
                                'KODE_BRG' => '0810357',
                                'NAMA_BRG' => 'SUKRO OVEN 25GR RASA BAWANG',
                                'JUMLAH' => 2.0,
                            ],
                        ],
                    ],
                ],
            ]);

        $this->artisan('aminmart:transaction', [
            'transaction_id' => '00018',
            'transaction_date' => '2026-05-01',
        ])
            ->expectsOutputToContain('01-260501/00018')
            ->assertSuccessful();
    }

    public function test_it_returns_failure_when_transaction_lookup_throws_an_exception(): void
    {
        $finder = $this->mock(AminmartTransactionFinder::class);

        $finder->shouldReceive('findByTransactionId')
            ->once()
            ->with('00018', '2026-05-01')
            ->andThrow(new \RuntimeException('Test lookup failure.'));

        $this->artisan('aminmart:transaction', [
            'transaction_id' => '00018',
            'transaction_date' => '2026-05-01',
        ])
            ->expectsOutputToContain('Test lookup failure.')
            ->assertFailed();
    }
}
