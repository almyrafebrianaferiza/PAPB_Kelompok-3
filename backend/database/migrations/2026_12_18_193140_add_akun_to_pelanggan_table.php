<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Akun pelanggan untuk login JWT: email unik dan kata sandi ter-hash.
     * token_statis dibuat nullable karena akun baru tidak memakainya lagi.
     */
    public function up(): void
    {
        Schema::table('pelanggan', function (Blueprint $table) {
            $table->string('email', 150)->nullable()->unique()->after('nama');
            $table->string('password')->nullable()->after('email');
            $table->string('no_hp', 20)->nullable()->after('password');
            $table->string('token_statis', 64)->nullable()->change();
        });
    }

    public function down(): void
    {
        Schema::table('pelanggan', function (Blueprint $table) {
            $table->dropUnique(['email']);
            $table->dropColumn(['email', 'password', 'no_hp']);
        });
    }
};
