<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Titik lokasi penerima yang dipilih di peta. Boleh kosong: alamat tetap
     * bisa diisi manual dan pesanan lama tidak punya koordinat.
     */
    public function up(): void
    {
        Schema::table('pesanan', function (Blueprint $table) {
            $table->decimal('lat_penerima', 10, 7)->nullable()->after('zona_tujuan');
            $table->decimal('lng_penerima', 10, 7)->nullable()->after('lat_penerima');
        });
    }

    public function down(): void
    {
        Schema::table('pesanan', function (Blueprint $table) {
            $table->dropColumn(['lat_penerima', 'lng_penerima']);
        });
    }
};
