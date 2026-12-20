<?php

namespace App\\Providers;

use Illuminate\\Support\\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        //
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        $settingsPath = storage_path('app/aminmart/settings.json');

        if (! is_file($settingsPath) || ! is_readable($settingsPath)) {
            return;
        }

        $settingsContent = file_get_contents($settingsPath);

        if ($settingsContent === false) {
            return;
        }

        $settings = json_decode($settingsContent, true);

        if (
            ! is_array($settings)
            || ! is_string($settings['database_path'] ?? null)
            || trim($settings['database_path']) === ''
        ) {
            return;
        }

        config([
            'aminmart.database_path' => $settings['database_path'],
        ]);
    }
}
