<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\Aminmart\AminmartTransactionFinder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use JsonException;
use Throwable;

class AminmartCashlessTransactionController extends Controller
{
    private const COMMAND_PREFIX = 'TRANSAKSI CASHLESS';

    public function __invoke(
        Request $request,
        AminmartTransactionFinder $finder
    ): JsonResponse {
        try {
            $payload = $this->parsePayload($request->getContent());
        } catch (JsonException | \InvalidArgumentException $exception) {
            return response()->json([
                'success' => false,
                'message' => $exception->getMessage(),
            ], 422);
        }

        try {
            $result = $finder->findByTransactionId(
                $payload['trx_id'],
                $payload['tanggal']
            );
        } catch (\InvalidArgumentException $exception) {
            return response()->json([
                'success' => false,
                'message' => $exception->getMessage(),
            ], 422);
        } catch (Throwable $exception) {
            report($exception);

            return response()->json([
                'success' => false,
                'message' => 'Transaksi tidak dapat dibaca dari sumber POS.',
            ], 500);
        }

        $machinePrefix = $payload['mesin_id'] . '-';

        $transactions = array_values(array_filter(
            $result['transactions'],
            fn (array $transaction): bool => str_starts_with(
                $transaction['transaction_number'],
                $machinePrefix
            )
        ));

        if ($transactions === []) {
            return response()->json([
                'success' => false,
                'message' => 'Transaksi tidak ditemukan untuk parameter yang diberikan.',
                'request' => $payload,
                'data' => [
                    'transaction_count' => 0,
                    'transactions' => [],
                    'total_transaksi' => 0,
                ],
            ], 404);
        }

        $totalTransaksi = 0;

        foreach ($transactions as $transaction) {
            foreach ($transaction['items'] as $item) {
                $jumlah = is_numeric($item['JUMLAH'] ?? null)
                    ? (float) $item['JUMLAH']
                    : 0;

                $hargaJual = is_numeric($item['HRG_JUAL'] ?? null)
                    ? (float) $item['HRG_JUAL']
                    : 0;

                $totalTransaksi += $jumlah * $hargaJual;
            }
        }

        return response()->json([
            'success' => true,
            'message' => 'Transaksi berhasil ditemukan.',
            'request' => $payload,
            'data' => [
                'transaction_count' => count($transactions),
                'transactions' => $transactions,
                'total_transaksi' => $totalTransaksi,
            ],
        ]);
    }

    /**
     * @return array{
     *     trx_id: string,
     *     tanggal: string,
     *     unit_id: string,
     *     kasir_id: string,
     *     mesin_id: string
     * }
     */
    private function parsePayload(string $content): array
    {
        $parts = explode('|', trim($content), 2);

        if (
            count($parts) !== 2
            || trim($parts[0]) !== self::COMMAND_PREFIX
        ) {
            throw new \InvalidArgumentException(
                'Format request harus menggunakan TRANSAKSI CASHLESS|{JSON}.'
            );
        }

        try {
            $payload = json_decode(
                trim($parts[1]),
                true,
                512,
                JSON_THROW_ON_ERROR
            );
        } catch (JsonException $exception) {
            throw new JsonException(
                'Bagian parameter setelah tanda | harus berupa JSON yang valid.',
                0,
                $exception
            );
        }

        if (! is_array($payload) || array_is_list($payload)) {
            throw new \InvalidArgumentException(
                'Parameter transaksi harus berupa object JSON.'
            );
        }

        $requiredFields = [
            'trx_id',
            'tanggal',
            'unit_id',
            'kasir_id',
            'mesin_id',
        ];

        foreach ($requiredFields as $field) {
            if (
                ! array_key_exists($field, $payload)
                || (! is_string($payload[$field]) && ! is_int($payload[$field]))
                || trim((string) $payload[$field]) === ''
            ) {
                throw new \InvalidArgumentException(
                    "Parameter [{$field}] wajib diisi dengan teks atau angka."
                );
            }

            $payload[$field] = trim((string) $payload[$field]);
        }

        if (preg_match('/^[0-9]{1,20}$/D', $payload['trx_id']) !== 1) {
            throw new \InvalidArgumentException(
                'trx_id harus terdiri dari 1 sampai 20 digit angka.'
            );
        }

        if (preg_match('/^[0-9]{1,20}$/D', $payload['unit_id']) !== 1) {
            throw new \InvalidArgumentException(
                'unit_id harus terdiri dari 1 sampai 20 digit angka.'
            );
        }

        if (preg_match('/^[A-Za-z0-9_-]{1,30}$/D', $payload['kasir_id']) !== 1) {
            throw new \InvalidArgumentException(
                'kasir_id hanya boleh berisi huruf, angka, garis bawah, atau tanda hubung.'
            );
        }

        if (preg_match('/^[0-9]{1,10}$/D', $payload['mesin_id']) !== 1) {
            throw new \InvalidArgumentException(
                'mesin_id harus terdiri dari 1 sampai 10 digit angka.'
            );
        }

        return [
            'trx_id' => $payload['trx_id'],
            'tanggal' => $payload['tanggal'],
            'unit_id' => $payload['unit_id'],
            'kasir_id' => $payload['kasir_id'],
            'mesin_id' => $payload['mesin_id'],
        ];
    }
}
