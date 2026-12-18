<?php

namespace Database\Seeders;

use App\Models\Pelanggan;
use Illuminate\Database\Seeder;

class PelangganSeeder extends Seeder
{
    /**
     * Akun uji pembeli untuk login mobile: pembeli@zenvora.test / zenvora2026.
     * token_statis dipertahankan sementara agar middleware lama tetap jalan
     * sampai diganti JWT.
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
                'token_statis' => config('zenvora.token_pembeli'),
            ]
        );
    }
}
