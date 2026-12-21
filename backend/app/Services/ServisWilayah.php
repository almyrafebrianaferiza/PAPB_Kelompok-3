<?php

namespace App\Services;

/**
 * Daftar kota tujuan dan zona pengirimannya, dihitung dari kota asal toko (Malang).
 */
class ServisWilayah
{
    public const ZONA_KOTA = 'kota';

    public const ZONA_JAWA = 'jawa';

    public const ZONA_NUSANTARA = 'nusantara';

    /**
     * @return list<array{id: int, nama: string, provinsi: string, zona: string, label: string}>
     */
    public function semua(): array
    {
        return array_map(
            fn (array $kota): array => $this->lengkapi($kota),
            config('wilayah.kota', [])
        );
    }

    /**
     * @return array{id: int, nama: string, provinsi: string, zona: string, label: string}|null
     */
    public function cari(int $id): ?array
    {
        foreach (config('wilayah.kota', []) as $kota) {
            if ($kota['id'] === $id) {
                return $this->lengkapi($kota);
            }
        }

        return null;
    }

    /**
     * @param  array{id: int, nama: string, provinsi: string}  $kota
     */
    public function zona(array $kota): string
    {
        if (in_array($kota['id'], config('wilayah.kota_asal', []), true)) {
            return self::ZONA_KOTA;
        }

        if (in_array($kota['provinsi'], config('wilayah.provinsi_jawa', []), true)) {
            return self::ZONA_JAWA;
        }

        return self::ZONA_NUSANTARA;
    }

    /**
     * @param  array{id: int, nama: string, provinsi: string}  $kota
     * @return array{id: int, nama: string, provinsi: string, zona: string, label: string}
     */
    private function lengkapi(array $kota): array
    {
        return [
            'id' => $kota['id'],
            'nama' => $kota['nama'],
            'provinsi' => $kota['provinsi'],
            'zona' => $this->zona($kota),
            'label' => "{$kota['nama']}, {$kota['provinsi']}",
        ];
    }
}
