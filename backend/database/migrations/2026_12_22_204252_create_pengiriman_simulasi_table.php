<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Satu simulasi perjalanan kurir per pesanan. Posisi dihitung dari waktu
     * berjalan sepanjang rute tersimpan, sehingga hasilnya sama di S2 maupun S3
     * dan tidak kembali ke awal saat halaman dibuka ulang.
     */
    public function up(): void
    {
        Schema::create('pengiriman_simulasi', function (Blueprint $table) {
            $table->id();
            $table->foreignId('pesanan_id')->unique()->constrained('pesanan')->cascadeOnDelete();
            $table->foreignId('kurir_simulasi_id')->constrained('kurir_simulasi');
            $table->string('kendaraan', 20);
            $table->decimal('lat_asal', 10, 7);
            $table->decimal('lng_asal', 10, 7);
            $table->decimal('lat_tujuan', 10, 7)->nullable();
            $table->decimal('lng_tujuan', 10, 7)->nullable();
            $table->json('rute')->nullable();          // [[lat, lng], ...]
            $table->string('sumber_rute', 20);         // osrm | perkiraan | tanpa_peta
            $table->unsignedInteger('jarak_meter')->default(0);
            $table->unsignedInteger('durasi_detik');
            $table->timestamp('mulai_pada');
            $table->string('status', 30)->default('disiapkan'); // disiapkan | diambil | perjalanan | hampir_sampai | tiba
            $table->unsignedTinyInteger('progres')->default(0); // 0–100
            $table->decimal('lat_terakhir', 10, 7)->nullable();
            $table->decimal('lng_terakhir', 10, 7)->nullable();
            $table->timestamp('tiba_pada')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('pengiriman_simulasi');
    }
};
