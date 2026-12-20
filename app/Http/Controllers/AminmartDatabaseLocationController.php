<?php

namespace App\\Http\\Controllers;

use App\\Services\\Aminmart\\MyisamFileReader;
use Illuminate\\Http\\RedirectResponse;
use Illuminate\\Http\\Request;
use Illuminate\\View\\View;
use RuntimeException;
use Throwable;

class AminmartDatabaseLocationController extends Controller
{
    public function edit(
        Request $request,
        MyisamFileReader $fileReader
    ): View {
        abort_unless(
            in_array($request->ip(), ['127.0.0.1', '::1'], true),
            403
        );

        $activePath = config('aminmart.database_path');
        $inspection = null;
        $inspectionError = null;

        try {
            $inspection = $fileReader->inspect('djual');
        } catch (Throwable $exception) {
            $inspectionError = $exception->getMessage();
        }

        return view('aminmart.database-location', [
            'activePath' => $activePath,
            'inspection' => $inspection,
            'inspectionError' => $inspectionError,
        ]);
    }

    public function update(
        Request $request,
        MyisamFileReader $fileReader
    ): RedirectResponse {
        abort_unless(
            in_array($request->ip(), ['127.0.0.1', '::1'], true),
            403
        );

        $validated = $request->validate([
            'database_path' => ['required', 'string', 'max:1024'],
        ]);

        $requestedPath = trim($validated['database_path']);
        $resolvedPath = realpath($requestedPath);

        if (
            $resolvedPath === false
            || ! is_dir($resolvedPath)
            || ! is_readable($resolvedPath)
        ) {
            return back()
                ->withInput()
                ->withErrors([
                    'database_path' => 'Folder tidak ditemukan atau tidak dapat dibaca oleh aplikasi.',
                ]);
        }

        $previousPath = config('aminmart.database_path');
        config(['aminmart.database_path' => $resolvedPath]);

        try {
            $inspection = $fileReader->inspect('djual');
        } catch (Throwable $exception) {
            config(['aminmart.database_path' => $previousPath]);

            return back()
                ->withInput()
                ->withErrors([
                    'database_path' => $exception->getMessage(),
                ]);
        }

        $settingsDirectory = storage_path('app/aminmart');
        $settingsPath = $settingsDirectory . DIRECTORY_SEPARATOR . 'settings.json';

        if (
            ! is_dir($settingsDirectory)
            && ! mkdir($settingsDirectory, 0775, true)
            && ! is_dir($settingsDirectory)
        ) {
            config(['aminmart.database_path' => $previousPath]);

            throw new RuntimeException(
                'Folder penyimpanan pengaturan Aminmart tidak dapat dibuat.'
            );
        }

        $temporaryPath = $settingsPath
            . '.'
            . bin2hex(random_bytes(8))
            . '.tmp';

        $settings = json_encode(
            [
                'database_path' => $inspection['directory'],
            ],
            JSON_PRETTY_PRINT | JSON_THROW_ON_ERROR
        );

        if (file_put_contents($temporaryPath, $settings, LOCK_EX) === false) {
            config(['aminmart.database_path' => $previousPath]);

            throw new RuntimeException(
                'Pengaturan lokasi database Aminmart tidak dapat disimpan.'
            );
        }

        if (! rename($temporaryPath, $settingsPath)) {
            @unlink($temporaryPath);
            config(['aminmart.database_path' => $previousPath]);

            throw new RuntimeException(
                'Pengaturan lokasi database Aminmart tidak dapat diterapkan.'
            );
        }

        return redirect()
            ->route('aminmart.settings.database')
            ->with('success', 'Lokasi database berhasil divalidasi dan disimpan.');
    }
}
