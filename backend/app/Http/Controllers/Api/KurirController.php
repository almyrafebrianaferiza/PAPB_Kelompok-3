<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Keranjang;
use App\Models\Kurir;
use App\Services\ServisOngkir;
use App\Services\ServisWilayah;
use App\Support\Respons;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class KurirController extends Controller
{
    public function __construct(
        protected ServisWilayah $servisWilayah,
        protected ServisOngkir $servisOngkir
    ) {}

    /**
     * GET /api/kurir
     *
     * - ?opsi=kota  : daftar kota tujuan beserta zonanya.
     * - ?kota_id=N  : hanya kurir yang melayani zona kota tersebut.
     * - tanpa query : semua kurir aktif.
     *
     * Setiap kurir membawa estimasi ongkir keranjang dan apakah berat keranjang masih muat.
     */
    public function index(Request $request): JsonResponse
    {
        if ($request->query('opsi') === 'kota') {
            return Respons::sukses($this->servisWilayah->semua(), 'Daftar kota pengiriman berhasil diambil', 200);
        }

        $query = Kurir::where('aktif', true)->orderBy('id', 'asc');

        if ($request->filled('kota_id')) {
            $kota = $this->servisWilayah->cari((int) $request->query('kota_id'));

            if ($kota === null) {
                return Respons::gagal('Data yang dikirim tidak lengkap', 422, [
                    'kota_id' => ['Kota tujuan tidak dikenal'],
                ]);
            }

            $query->where('zona', $kota['zona']);
        }

        $pelanggan = $request->attributes->get('pelanggan');
        $cartItems = Keranjang::with('produk')->where('pelanggan_id', $pelanggan->id)->get();

        $totalBeratGram = 0;
        $subtotal = 0;

        foreach ($cartItems as $c) {
            if ($c->produk) {
                $totalBeratGram += $c->produk->berat_gram * $c->jumlah;
                $subtotal += $c->produk->harga * $c->jumlah;
            }
        }

        $beratKgTertagih = $totalBeratGram > 0 ? (int) ceil($totalBeratGram / 1000) : 0;

        $result = $query->get()->map(function (Kurir $k) use ($beratKgTertagih, $subtotal, $totalBeratGram) {
            $ongkir = $beratKgTertagih * $k->tarif_per_kg;
            $alasan = $this->servisOngkir->alasanMelebihiBatas($k, $totalBeratGram);

            return [
                'id' => $k->id,
                'nama' => $k->nama,
                'wilayah' => $k->wilayah,
                'zona' => $k->zona,
                'tarif_per_kg' => $k->tarif_per_kg,
                'max_berat_gram' => $k->max_berat_gram,
                'berat_kg_tertagih' => $beratKgTertagih,
                'ongkir' => $ongkir,
                'total_estimasi' => $subtotal + $ongkir,
                'bisa_dipakai' => $alasan === null,
                'alasan' => $alasan,
            ];
        });

        return Respons::sukses($result, 'Daftar kurir berhasil diambil', 200);
    }
}
