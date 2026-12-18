<?php

namespace App\Http\Controllers\Api;

use App\Enums\StatusPesanan;
use App\Exceptions\GerbangPembayaranException;
use App\Http\Controllers\Controller;
use App\Models\Pembayaran;
use App\Models\Pesanan;
use App\Services\ServisMidtrans;
use App\Support\Respons;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

class PembayaranController extends Controller
{
    public function __construct(
        protected ServisMidtrans $servisMidtrans
    ) {}

    /**
     * POST /api/pesanan/{id}/bayar
     * Membuat transaksi Snap. Dipanggil berulang tetap memakai transaksi yang sama.
     */
    public function bayar(Request $request, int $id): JsonResponse
    {
        $pelanggan = $request->attributes->get('pelanggan');

        if (! Pesanan::where('id', $id)->where('pelanggan_id', $pelanggan->id)->exists()) {
            return Respons::gagal('Pesanan tidak ditemukan', 404);
        }

        try {
            $pembayaran = DB::transaction(function () use ($id) {
                // Baris dikunci agar dua permintaan bersamaan hanya membuat satu transaksi Snap.
                $pesanan = Pesanan::lockForUpdate()->findOrFail($id);

                if ($pesanan->status !== StatusPesanan::MenungguPembayaran->value) {
                    return null;
                }

                return $pesanan->pembayaran()->first() ?? $this->simpanTransaksi($pesanan);
            });
        } catch (GerbangPembayaranException $e) {
            Log::error('Pembuatan transaksi Midtrans gagal: '.$e->getMessage(), ['pesanan_id' => $id]);

            return Respons::gagal('Layanan pembayaran sedang tidak tersedia, coba lagi nanti', 502);
        }

        if (! $pembayaran) {
            return Respons::gagal('Pesanan tidak dalam status menunggu pembayaran', 409);
        }

        return Respons::sukses([
            'order_id' => $pembayaran->order_id,
            'snap_token' => $pembayaran->snap_token,
            'redirect_url' => $pembayaran->redirect_url,
        ], 'Transaksi pembayaran siap', 200);
    }

    private function simpanTransaksi(Pesanan $pesanan): Pembayaran
    {
        $transaksi = $this->servisMidtrans->buatTransaksi($pesanan);

        return $pesanan->pembayaran()->create([
            'order_id' => $pesanan->nomor_pesanan,
            'snap_token' => $transaksi['token'],
            'redirect_url' => $transaksi['redirect_url'],
            'gross_amount' => $pesanan->total,
            'status' => 'pending',
        ]);
    }
}
