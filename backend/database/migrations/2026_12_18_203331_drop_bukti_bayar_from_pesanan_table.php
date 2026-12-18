<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Pembayaran kini lewat payment gateway, jadi bukti transfer manual
     * tidak dipakai lagi.
     */
    public function up(): void
    {
        Schema::table('pesanan', function (Blueprint $table) {
            $table->dropColumn(['bukti_bayar_path', 'bukti_bayar_diunggah_pada', 'catatan_penolakan_bukti']);
        });
    }

    public function down(): void
    {
        Schema::table('pesanan', function (Blueprint $table) {
            $table->string('bukti_bayar_path')->nullable()->after('nomor_resi');
            $table->timestamp('bukti_bayar_diunggah_pada')->nullable()->after('bukti_bayar_path');
            $table->string('catatan_penolakan_bukti', 255)->nullable()->after('bukti_bayar_diunggah_pada');
        });
    }
};
