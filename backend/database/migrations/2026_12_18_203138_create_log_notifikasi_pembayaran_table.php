<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Setiap notifikasi gateway dicatat apa adanya, termasuk yang ditolak
     * atau ganda, supaya dapat diperlihatkan saat audit dan demo.
     */
    public function up(): void
    {
        Schema::create('log_notifikasi_pembayaran', function (Blueprint $table) {
            $table->id();
            $table->string('order_id', 50)->nullable()->index();
            $table->string('transaction_status', 30)->nullable();
            $table->string('status_code', 10)->nullable();
            $table->string('gross_amount', 30)->nullable();
            $table->boolean('signature_valid')->default(false);
            $table->boolean('diproses')->default(false);
            $table->string('alasan', 100)->nullable();
            $table->string('server', 50)->nullable();
            $table->json('payload');
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('log_notifikasi_pembayaran');
    }
};
