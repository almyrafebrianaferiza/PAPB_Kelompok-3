<?php

namespace App\Services;

use Illuminate\Http\Client\PendingRequest;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Throwable;

/**
 * Layanan peta tanpa API key: rute jalan (OSRM) dan pencarian koordinat
 * (Nominatim). Kegagalan layanan luar tidak pernah melempar galat; pemanggil
 * menerima null lalu memakai cadangan.
 */
class ServisPeta
{
    /** Jumlah titik rute maksimum yang disimpan agar respons tetap ringan. */
    public const MAKS_TITIK_RUTE = 400;

    private const JARI_JARI_BUMI_METER = 6371000;

    /**
     * Rute jalan dari OSRM.
     *
     * @return array{titik: list<array{0: float, 1: float}>, jarak_meter: int}|null
     */
    public function rute(float $latAsal, float $lngAsal, float $latTujuan, float $lngTujuan): ?array
    {
        $dasar = rtrim((string) config('pengiriman.layanan.rute_url'), '/');
        if ($dasar === '') {
            return null;
        }

        $url = sprintf('%s/route/v1/driving/%F,%F;%F,%F', $dasar, $lngAsal, $latAsal, $lngTujuan, $latTujuan);

        try {
            $respons = $this->klien()->get($url, ['overview' => 'full', 'geometries' => 'geojson']);
            $rute = $respons->json('routes.0');

            if (! $respons->successful() || $respons->json('code') !== 'Ok' || ! is_array($rute)) {
                return null;
            }

            $titik = array_map(
                fn (array $koordinat): array => [(float) $koordinat[1], (float) $koordinat[0]],
                $rute['geometry']['coordinates'] ?? []
            );

            if (count($titik) < 2) {
                return null;
            }

            return [
                'titik' => $this->sederhanakan($titik),
                'jarak_meter' => (int) round($rute['distance'] ?? $this->panjangRute($titik)),
            ];
        } catch (Throwable $galat) {
            Log::warning('Rute OSRM gagal: '.$galat->getMessage());

            return null;
        }
    }

    /**
     * Koordinat dari teks alamat (Nominatim), dibatasi ke Indonesia.
     *
     * @return array{0: float, 1: float}|null
     */
    public function cariKoordinat(string $teks): ?array
    {
        $dasar = rtrim((string) config('pengiriman.layanan.geocoding_url'), '/');
        if ($dasar === '' || trim($teks) === '') {
            return null;
        }

        try {
            $respons = $this->klien()->get($dasar.'/search', [
                'q' => $teks,
                'format' => 'json',
                'limit' => 1,
                'countrycodes' => 'id',
            ]);
            $hasil = $respons->json('0');

            if (! $respons->successful() || ! is_array($hasil) || ! isset($hasil['lat'], $hasil['lon'])) {
                return null;
            }

            return [(float) $hasil['lat'], (float) $hasil['lon']];
        } catch (Throwable $galat) {
            Log::warning('Geocoding Nominatim gagal: '.$galat->getMessage());

            return null;
        }
    }

    /**
     * Rute cadangan bila OSRM tidak tersedia: lengkung halus (Bezier kuadratik)
     * yang belok ke satu sisi, bukan garis lurus. $benih membuat setiap
     * pesanan punya lengkung berbeda namun tetap sama setiap kali dihitung.
     *
     * @return list<array{0: float, 1: float}>
     */
    public function rutePerkiraan(float $latAsal, float $lngAsal, float $latTujuan, float $lngTujuan, int $benih): array
    {
        $arah = $benih % 2 === 0 ? 1 : -1;
        $kekuatan = 0.12 + (($benih * 37) % 13) / 100; // 0.12–0.24 dari panjang garis

        $tengahLat = ($latAsal + $latTujuan) / 2;
        $tengahLng = ($lngAsal + $lngTujuan) / 2;
        // Vektor tegak lurus terhadap arah asal→tujuan
        $kendaliLat = $tengahLat + $arah * $kekuatan * -($lngTujuan - $lngAsal);
        $kendaliLng = $tengahLng + $arah * $kekuatan * ($latTujuan - $latAsal);

        $titik = [];
        $langkah = 60;
        for ($i = 0; $i <= $langkah; $i++) {
            $t = $i / $langkah;
            $u = 1 - $t;
            $titik[] = [
                round($u * $u * $latAsal + 2 * $u * $t * $kendaliLat + $t * $t * $latTujuan, 7),
                round($u * $u * $lngAsal + 2 * $u * $t * $kendaliLng + $t * $t * $lngTujuan, 7),
            ];
        }

        return $titik;
    }

    /**
     * @param  list<array{0: float, 1: float}>  $titik
     */
    public function panjangRute(array $titik): float
    {
        $total = 0.0;
        for ($i = 1, $n = count($titik); $i < $n; $i++) {
            $total += $this->jarak($titik[$i - 1], $titik[$i]);
        }

        return $total;
    }

    /**
     * Jarak dua titik (meter), rumus haversine.
     *
     * @param  array{0: float, 1: float}  $a
     * @param  array{0: float, 1: float}  $b
     */
    public function jarak(array $a, array $b): float
    {
        $dLat = deg2rad($b[0] - $a[0]);
        $dLng = deg2rad($b[1] - $a[1]);
        $h = sin($dLat / 2) ** 2 + cos(deg2rad($a[0])) * cos(deg2rad($b[0])) * sin($dLng / 2) ** 2;

        return 2 * self::JARI_JARI_BUMI_METER * asin(min(1.0, sqrt($h)));
    }

    /**
     * Mengurangi titik rute panjang secara merata; titik awal dan akhir tetap.
     *
     * @param  list<array{0: float, 1: float}>  $titik
     * @return list<array{0: float, 1: float}>
     */
    private function sederhanakan(array $titik): array
    {
        $n = count($titik);
        if ($n <= self::MAKS_TITIK_RUTE) {
            return $titik;
        }

        $hasil = [];
        $langkah = ($n - 1) / (self::MAKS_TITIK_RUTE - 1);
        for ($i = 0; $i < self::MAKS_TITIK_RUTE; $i++) {
            $hasil[] = $titik[(int) round($i * $langkah)];
        }

        return $hasil;
    }

    private function klien(): PendingRequest
    {
        return Http::timeout((int) config('pengiriman.layanan.batas_waktu_detik', 6))
            ->withHeaders([
                'User-Agent' => (string) config('pengiriman.layanan.user_agent'),
                'Accept-Language' => 'id',
            ]);
    }
}
