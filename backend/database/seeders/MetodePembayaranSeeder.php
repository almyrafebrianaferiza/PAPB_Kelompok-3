<?php

namespace Database\Seeders;

use App\Models\MetodePembayaran;
use Illuminate\Database\Seeder;

class MetodePembayaranSeeder extends Seeder
{
    public function run(): void
    {
        // Semua pembayaran lewat payment gateway; pilihan bank/e-wallet ada di halaman Midtrans.
        MetodePembayaran::updateOrCreate(
            ['id' => 1],
            ['kode' => 'midtrans', 'nama' => 'Pembayaran Online (Midtrans)', 'aktif' => true]
        );

        // Metode lama (tunai, transfer manual) pada database yang sudah ada dinonaktifkan.
        MetodePembayaran::where('id', '!=', 1)->update(['aktif' => false]);
    }
}
