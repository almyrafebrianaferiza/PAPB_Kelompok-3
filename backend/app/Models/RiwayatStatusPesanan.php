<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class RiwayatStatusPesanan extends Model
{
    public const UPDATED_AT = null;

    protected $table = 'riwayat_status_pesanan';

    protected $fillable = [
        'pesanan_id',
        'status_dari',
        'status_ke',
        'oleh',
        'catatan',
    ];

    public function pesanan(): BelongsTo
    {
        return $this->belongsTo(Pesanan::class, 'pesanan_id');
    }
}
