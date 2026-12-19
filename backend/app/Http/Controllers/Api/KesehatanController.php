<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Support\Respons;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;
use Throwable;

class KesehatanController extends Controller
{
    /**
     * GET /api/kesehatan — keadaan server ini beserta koneksi baca (replika
     * lokal) dan tulis (primary). Tanpa data rahasia.
     */
    public function __invoke(): JsonResponse
    {
        $baca = $this->tersambung(fn () => DB::connection()->getReadPdo()->query('select 1'));
        $tulis = $this->tersambung(fn () => DB::connection()->getPdo()->query('select 1'));

        $data = [
            'server' => config('app.nama_server'),
            'waktu' => now()->toISOString(),
            'db_baca_ok' => $baca,
            'db_tulis_ok' => $tulis,
        ];

        return $baca && $tulis
            ? Respons::sukses($data, 'Server sehat', 200)
            : Respons::gagal('Koneksi database bermasalah', 503, null, $data);
    }

    private function tersambung(callable $periksa): bool
    {
        try {
            $periksa();

            return true;
        } catch (Throwable $galat) {
            report($galat);

            return false;
        }
    }
}
