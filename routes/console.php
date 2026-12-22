<?php

use App\Services\Aminmart\AminmartTransactionIndex;
use App\Services\Aminmart\MyisamFrmDefinitionReader;
use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

Artisan::command(
    'aminmart:index',
    function (
        MyisamFrmDefinitionReader $definitionReader,
        AminmartTransactionIndex $transactionIndex
    ) {
        $this->info('Memeriksa sumber data MyISAM dJual...');

        $schema = $definitionReader->read('djual');

        $this->info('Memulai atau memverifikasi index transaksi dJual.');
        $this->comment('Proses ini berjalan melalui PHP CLI dan tidak dibatasi timeout HTTP.');

        $transactionIndex->findOffsets(
            'djual',
            $schema,
            '0',
            '000000'
        );

        $this->info('Index transaksi dJual sudah tersedia dan valid.');

        return self::SUCCESS;
    }
)->purpose('Build or verify the Aminmart dJual transaction index');
