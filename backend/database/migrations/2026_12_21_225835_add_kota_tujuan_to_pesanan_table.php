<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('pesanan', function (Blueprint $table) {
            $table->string('kota_tujuan', 100)->nullable()->after('alamat_penerima');
            $table->string('zona_tujuan', 20)->nullable()->after('kota_tujuan');
        });
    }

    public function down(): void
    {
        Schema::table('pesanan', function (Blueprint $table) {
            $table->dropColumn(['kota_tujuan', 'zona_tujuan']);
        });
    }
};
