<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class LogNotifikasiPembayaran extends Model
{
    protected $table = 'log_notifikasi_pembayaran';

    protected $fillable = [
        'order_id',
        'transaction_status',
        'status_code',
        'gross_amount',
        'signature_valid',
        'diproses',
        'alasan',
        'server',
        'payload',
    ];

    /**
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'signature_valid' => 'boolean',
            'diproses' => 'boolean',
            'payload' => 'array',
        ];
    }
}
