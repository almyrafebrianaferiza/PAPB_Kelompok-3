<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

/**
 * Kurir fiktif untuk simulasi pengiriman; posisinya bukan GPS nyata.
 */
class KurirSimulasi extends Model
{
    protected $table = 'kurir_simulasi';

    protected $fillable = [
        'kode',
        'nama',
        'kendaraan',
        'plat_nomor',
        'aktif',
    ];

    protected $casts = [
        'aktif' => 'boolean',
    ];

    public function pengiriman(): HasMany
    {
        return $this->hasMany(PengirimanSimulasi::class, 'kurir_simulasi_id');
    }
}
