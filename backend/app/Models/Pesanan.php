<?php

namespace App\Models;

use App\Support\UrlMedia;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

class Pesanan extends Model
{
    protected $table = 'pesanan';

    protected $fillable = [
        'nomor_pesanan',
        'pelanggan_id',
        'kurir_id',
        'metode_pembayaran_id',
        'status',
        'nomor_resi',
        'foto_bukti_sampai',
        'nama_penerima',
        'alamat_penerima',
        'kota_tujuan',
        'zona_tujuan',
        'lat_penerima',
        'lng_penerima',
        'subtotal',
        'total_berat_gram',
        'berat_kg_tertagih',
        'tarif_per_kg_saat_pesan',
        'ongkir',
        'total',
        'kunci_idempoten',
    ];

    protected $casts = [
        'subtotal' => 'integer',
        'total_berat_gram' => 'integer',
        'berat_kg_tertagih' => 'integer',
        'tarif_per_kg_saat_pesan' => 'integer',
        'ongkir' => 'integer',
        'total' => 'integer',
        'lat_penerima' => 'float',
        'lng_penerima' => 'float',
    ];

    public function pelanggan(): BelongsTo
    {
        return $this->belongsTo(Pelanggan::class, 'pelanggan_id');
    }

    public function kurir(): BelongsTo
    {
        return $this->belongsTo(Kurir::class, 'kurir_id');
    }

    public function metodePembayaran(): BelongsTo
    {
        return $this->belongsTo(MetodePembayaran::class, 'metode_pembayaran_id');
    }

    public function pembayaran(): HasOne
    {
        return $this->hasOne(Pembayaran::class, 'pesanan_id');
    }

    public function pengirimanSimulasi(): HasOne
    {
        return $this->hasOne(PengirimanSimulasi::class, 'pesanan_id');
    }

    public function getFotoBuktiUrlAttribute(): ?string
    {
        return UrlMedia::untuk($this->foto_bukti_sampai);
    }

    public function riwayatStatus(): HasMany
    {
        return $this->hasMany(RiwayatStatusPesanan::class, 'pesanan_id')
            ->orderBy('created_at')
            ->orderBy('id');
    }

    public function detail(): HasMany
    {
        return $this->hasMany(DetailPesanan::class, 'pesanan_id');
    }
}
