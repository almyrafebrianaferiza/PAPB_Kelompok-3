<?php

namespace Database\Seeders;

use App\Models\Pelanggan;
use Illuminate\Database\Seeder;

class PelangganSeeder extends Seeder
{
    /**
     * Akun uji pembeli untuk login mobile: pembeli@zenvora.test / zenvora2026.
     */
    public function run(): void
    {
        Pelanggan::updateOrCreate(
            ['id' => 1],
            [
                'nama' => 'Pembeli Zenvora',
                'email' => 'pembeli@zenvora.test',
                'password' => 'zenvora2026',
                'no_hp' => '081234567890',
            ]
        );
    }
}
