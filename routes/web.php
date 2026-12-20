<?php

use App\\Http\\Controllers\\AminmartDatabaseLocationController;
use Illuminate\\Support\\Facades\\Route;

Route::get('/', function () {
    return redirect()->route('aminmart.settings.database');
});

Route::get(
    '/settings/database',
    [AminmartDatabaseLocationController::class, 'edit']
)->name('aminmart.settings.database');

Route::post(
    '/settings/database',
    [AminmartDatabaseLocationController::class, 'update']
)->name('aminmart.settings.database.update');
