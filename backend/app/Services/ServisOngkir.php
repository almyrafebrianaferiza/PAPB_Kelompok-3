<?php

namespace App\Services;

use App\Exceptions\BentrokException;
use App\Models\Kurir;
use Illuminate\Support\Collection;

class ServisOngkir
{
    /**
     * Menghitung subtotal, total berat, kg tertagih, ongkir, dan total pesanan.
     *
     * Rumus resmi domain Elektronik & Gawai:
     * total_berat_gram  = Σ (berat_gram_satuan × jumlah)
     * berat_kg_tertagih = ceil(total_berat_gram / 1000)
     * ongkir            = berat_kg_tertagih × tarif_per_kg_kurir
     * total             = subtotal + ongkir
     *
     * @throws BentrokException bila total berat melebihi batas angkut kurir
     */
    public function hitung(Collection $keranjang, Collection $produkMap, int $kurirId): array
    {
        $kurir = Kurir::where('id', $kurirId)->where('aktif', true)->firstOrFail();

        $subtotal = 0;
        $totalBeratGram = 0;

        foreach ($keranjang as $item) {
            $prod = $produkMap->get($item->produk_id);
            if ($prod) {
                $subtotalItem = $prod->harga * $item->jumlah;
                $subtotal += $subtotalItem;
                $totalBeratGram += $prod->berat_gram * $item->jumlah;
            }
        }

        $alasan = $this->alasanMelebihiBatas($kurir, $totalBeratGram);
        if ($alasan !== null) {
            throw new BentrokException($alasan, [
                'total_berat_gram' => $totalBeratGram,
                'max_berat_gram' => $kurir->max_berat_gram,
            ]);
        }

        $beratKgTertagih = (int) ceil($totalBeratGram / 1000);
        $ongkir = $beratKgTertagih * $kurir->tarif_per_kg;
        $total = $subtotal + $ongkir;

        return [
            'subtotal' => $subtotal,
            'total_berat_gram' => $totalBeratGram,
            'berat_kg_tertagih' => $beratKgTertagih,
            'tarif_per_kg' => $kurir->tarif_per_kg,
            'ongkir' => $ongkir,
            'total' => $total,
            'kurir' => $kurir,
        ];
    }

    /**
     * Pesan penolakan bila berat kiriman melebihi batas kurir, atau null bila masih muat.
     */
    public function alasanMelebihiBatas(Kurir $kurir, int $totalBeratGram): ?string
    {
        if ($totalBeratGram <= $kurir->max_berat_gram) {
            return null;
        }

        return sprintf(
            'Total berat %s kg melebihi batas %s kg untuk %s. Kurangi jumlah barang.',
            $this->formatKg($totalBeratGram),
            $this->formatKg($kurir->max_berat_gram),
            $kurir->nama
        );
    }

    private function formatKg(int $gram): string
    {
        return rtrim(rtrim(number_format($gram / 1000, 1, ',', '.'), '0'), ',');
    }
}
