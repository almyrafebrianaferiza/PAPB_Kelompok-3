<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Identitas kurir fiktif untuk simulasi pengiriman (bukan GPS nyata).
     */
    public function up(): void
    {
        Schema::create('kurir_simulasi', function (Blueprint $table) {
            $table->id();
            $table->string('kode', 20)->unique();
            $table->string('nama', 60);
            $table->string('kendaraan', 20); // motor | mobil_box
            $table->string('plat_nomor', 20);
            $table->boolean('aktif')->default(true);
            $table->timestamps();
        });

        // Data acuan ikut migrasi agar server cukup menjalankan `migrate` saat deploy.
        $sekarang = now();
        DB::table('kurir_simulasi')->insert(array_map(fn (array $kurir) => $kurir + [
            'aktif' => true,
            'created_at' => $sekarang,
            'updated_at' => $sekarang,
        ], [
            ['kode' => 'ZNV-K01', 'nama' => 'Budi', 'kendaraan' => 'motor', 'plat_nomor' => 'N 4512 ZV'],
            ['kode' => 'ZNV-K02', 'nama' => 'Andi', 'kendaraan' => 'motor', 'plat_nomor' => 'N 3178 ZV'],
            ['kode' => 'ZNV-K03', 'nama' => 'Rizky', 'kendaraan' => 'motor', 'plat_nomor' => 'N 6024 ZV'],
            ['kode' => 'ZNV-B01', 'nama' => 'Dimas', 'kendaraan' => 'mobil_box', 'plat_nomor' => 'N 8841 ZB'],
            ['kode' => 'ZNV-B02', 'nama' => 'Fajar', 'kendaraan' => 'mobil_box', 'plat_nomor' => 'N 9217 ZB'],
        ]));
    }

    public function down(): void
    {
        Schema::dropIfExists('kurir_simulasi');
    }
};
