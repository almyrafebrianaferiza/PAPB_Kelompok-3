<?php

namespace Database\Seeders;

use App\Models\Kurir;
use Illuminate\Database\Seeder;

class KurirSeeder extends Seeder
{
    public function run(): void
    {
        $kurirs = [
            ['id' => 1, 'nama' => 'Zenvora Kota', 'wilayah' => 'Malang Raya', 'zona' => 'kota', 'tarif_per_kg' => 4000, 'max_berat_gram' => 20000, 'aktif' => true],
            ['id' => 2, 'nama' => 'Zenvora Jawa', 'wilayah' => 'Luar kota (Pulau Jawa)', 'zona' => 'jawa', 'tarif_per_kg' => 7500, 'max_berat_gram' => 50000, 'aktif' => true],
            ['id' => 3, 'nama' => 'Zenvora Nusantara', 'wilayah' => 'Luar Pulau Jawa', 'zona' => 'nusantara', 'tarif_per_kg' => 15000, 'max_berat_gram' => 30000, 'aktif' => true],
        ];

        foreach ($kurirs as $k) {
            Kurir::updateOrCreate(['id' => $k['id']], $k);
        }
    }
}
