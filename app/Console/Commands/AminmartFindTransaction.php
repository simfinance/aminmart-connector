<?php

namespace App\Console\Commands;

use App\Services\Aminmart\AminmartTransactionFinder;
use Illuminate\Console\Command;
use Throwable;

class AminmartFindTransaction extends Command
{
    /**
     * The name and signature of the console command.
     *
     * @var string
     */
    protected $signature = 'aminmart:transaction
                            {transaction_id : Numeric suffix of the POS F_JUAL value}
                            {transaction_date : Transaction date in YYYY-MM-DD format}';

    /**
     * The console command description.
     *
     * @var string
     */
    protected $description = 'Find cashless transaction rows in the read-only Aminmart MyISAM source';

    /**
     * Execute the console command.
     */
    public function handle(AminmartTransactionFinder $finder): int
    {
        $transactionId = (string) $this->argument('transaction_id');
        $transactionDate = (string) $this->argument('transaction_date');

        try {
            $result = $finder->findByTransactionId(
                $transactionId,
                $transactionDate
            );
        } catch (Throwable $exception) {
            $this->components->error($exception->getMessage());

            return self::FAILURE;
        }

        $this->line(
            json_encode(
                $result,
                JSON_PRETTY_PRINT
                | JSON_UNESCAPED_UNICODE
                | JSON_UNESCAPED_SLASHES
                | JSON_INVALID_UTF8_SUBSTITUTE
            )
        );

        return self::SUCCESS;
    }
}
