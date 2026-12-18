<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Autentikasi kini memakai JWT, jadi kolom token statis tidak diperlukan lagi.
     */
    public function up(): void
    {
        Schema::table('pelanggan', function (Blueprint $table) {
            $table->dropUnique(['token_statis']);
            $table->dropColumn('token_statis');
        });
    }

    public function down(): void
    {
        Schema::table('pelanggan', function (Blueprint $table) {
            $table->string('token_statis', 64)->nullable()->unique();
        });
    }
};
