<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\DaftarPerangkatRequest;
use App\Models\PerangkatPelanggan;
use App\Support\Respons;
use Illuminate\Http\JsonResponse;

class PerangkatController extends Controller
{
    /**
     * POST /api/perangkat — mendaftarkan token FCM perangkat pembeli.
     *
     * Idempoten: token yang sama dikirim ulang (setiap aplikasi dibuka)
     * hanya memperbarui baris yang ada, termasuk bila perangkat berpindah akun.
     */
    public function store(DaftarPerangkatRequest $request): JsonResponse
    {
        $pelanggan = $request->attributes->get('pelanggan');
        $data = $request->validated();

        $perangkat = PerangkatPelanggan::updateOrCreate(
            ['token' => $data['token']],
            ['pelanggan_id' => $pelanggan->id, 'platform' => $data['platform'] ?? null]
        );

        return Respons::sukses(
            ['id' => $perangkat->id, 'platform' => $perangkat->platform],
            'Perangkat terdaftar untuk notifikasi',
            200
        );
    }
}
