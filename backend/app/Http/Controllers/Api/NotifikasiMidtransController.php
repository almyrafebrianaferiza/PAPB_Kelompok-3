<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\ServisNotifikasiPembayaran;
use App\Support\Respons;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class NotifikasiMidtransController extends Controller
{
    public function __construct(
        protected ServisNotifikasiPembayaran $servis
    ) {}

    /**
     * POST /api/pembayaran/notifikasi (publik, dipanggil server Midtrans).
     * Keaslian dijamin signature_key, bukan token JWT.
     */
    public function __invoke(Request $request): JsonResponse
    {
        [$kode, $pesan] = $this->servis->proses($request->all());

        return $kode === 200
            ? Respons::sukses(null, $pesan, 200)
            : Respons::gagal($pesan, $kode);
    }
}
