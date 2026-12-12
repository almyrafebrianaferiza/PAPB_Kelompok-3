<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\UnggahBuktiBayarRequest;
use App\Models\Pesanan;
use App\Services\ServisBuktiBayar;
use App\Services\ServisPesanan;
use App\Support\Respons;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\Response;

class BuktiBayarController extends Controller
{
    public function __construct(
        protected ServisBuktiBayar $servisBuktiBayar,
        protected ServisPesanan $servisPesanan
    ) {}

    /**
     * POST /api/pesanan/{id}/bukti-bayar (multipart, field "bukti")
     */
    public function store(UnggahBuktiBayarRequest $request, int $id): JsonResponse
    {
        $pesanan = $this->pesananMilikPembeli($request, $id);

        if (! $pesanan) {
            return Respons::gagal('Pesanan tidak ditemukan', 404);
        }

        $pesanan = $this->servisBuktiBayar->unggah(
            $pesanan->id,
            $request->file('bukti'),
            $request->hasHeader('X-Kunci-Idempoten')
        );

        return Respons::sukses(
            $this->servisPesanan->formatRincian($pesanan),
            'Bukti transfer terkirim, menunggu konfirmasi penjual',
            200
        );
    }

    /**
     * GET /api/pesanan/{id}/bukti-bayar (gambar JPEG milik pembeli sendiri)
     */
    public function show(Request $request, int $id): Response
    {
        $pesanan = $this->pesananMilikPembeli($request, $id);
        $jalur = $pesanan?->bukti_bayar_path;

        if (! $jalur || ! Storage::disk(ServisBuktiBayar::DISK)->exists($jalur)) {
            return Respons::gagal('Bukti transfer tidak ditemukan', 404);
        }

        return Storage::disk(ServisBuktiBayar::DISK)->response($jalur, null, [
            'Content-Type' => 'image/jpeg',
            'Cache-Control' => 'private, max-age=3600',
        ]);
    }

    private function pesananMilikPembeli(Request $request, int $id): ?Pesanan
    {
        $pelanggan = $request->attributes->get('pelanggan');

        return Pesanan::where('id', $id)
            ->where('pelanggan_id', $pelanggan->id)
            ->first();
    }
}
