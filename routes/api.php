<?php

use App\\Http\\Controllers\\Api\\AminmartCashlessTransactionController;
use Illuminate\\Support\\Facades\\Route;

Route::post(
    '/transaksi-cashless',
    AminmartCashlessTransactionController::class
)->name('api.aminmart.cashless-transaction');
