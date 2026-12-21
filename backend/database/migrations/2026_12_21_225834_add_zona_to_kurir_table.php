<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Zona dan batas berat ketiga kurir bawaan. Ditulis juga di sini (bukan
     * hanya di seeder) agar server produksi ikut berubah saat migrate.
     *
     * @var array<int, array{zona: string, wilayah: string, max_berat_gram: int}>
     */
    private array $kurirBawaan = [
        1 => ['zona' => 'kota', 'wilayah' => 'Malang Raya', 'max_berat_gram' => 20000],
        2 => ['zona' => 'jawa', 'wilayah' => 'Luar kota (Pulau Jawa)', 'max_berat_gram' => 50000],
        3 => ['zona' => 'nusantara', 'wilayah' => 'Luar Pulau Jawa', 'max_berat_gram' => 30000],
    ];

    public function up(): void
    {
        Schema::table('kurir', function (Blueprint $table) {
            $table->string('zona', 20)->default('nusantara')->after('wilayah');
            $table->unsignedInteger('max_berat_gram')->default(30000)->after('tarif_per_kg');
        });

        foreach ($this->kurirBawaan as $id => $kolom) {
            DB::table('kurir')->where('id', $id)->update($kolom);
        }
    }

    public function down(): void
    {
        Schema::table('kurir', function (Blueprint $table) {
            $table->dropColumn(['zona', 'max_berat_gram']);
        });
    }
};
