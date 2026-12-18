<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Satu pesanan hanya boleh punya satu transaksi gateway (unique pesanan_id),
     * dan order_id yang dikirim ke gateway tidak boleh kembar.
     */
    public function up(): void
    {
        Schema::create('pembayaran', function (Blueprint $table) {
            $table->id();
            $table->foreignId('pesanan_id')->unique()->constrained('pesanan');
            $table->string('order_id', 50)->unique();
            $table->string('snap_token', 100);
            $table->string('redirect_url', 255);
            $table->unsignedInteger('gross_amount');
            $table->string('status', 30)->default('pending');
            $table->string('jenis_pembayaran', 50)->nullable();
            $table->timestamp('dibayar_pada')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('pembayaran');
    }
};
