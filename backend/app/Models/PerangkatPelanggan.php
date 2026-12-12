<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PerangkatPelanggan extends Model
{
    protected $table = 'perangkat_pelanggan';

    protected $fillable = [
        'pelanggan_id',
        'token',
        'platform',
    ];

    public function pelanggan(): BelongsTo
    {
        return $this->belongsTo(Pelanggan::class, 'pelanggan_id');
    }
}
