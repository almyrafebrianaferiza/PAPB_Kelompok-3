<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * Simulasi perjalanan kurir untuk satu pesanan.
 *
 * @property list<array{0: float, 1: float}>|null $rute
 */
class PengirimanSimulasi extends Model
{
    public const STATUS_DISIAPKAN = 'disiapkan';

    public const STATUS_DIAMBIL = 'diambil';

    public const STATUS_PERJALANAN = 'perjalanan';

    public const STATUS_HAMPIR_SAMPAI = 'hampir_sampai';

    public const STATUS_TIBA = 'tiba';

    /** Urutan tahap perjalanan; dipakai agar setiap tahap dicatat tepat sekali. */
    public const URUTAN_STATUS = [
        self::STATUS_DISIAPKAN,
        self::STATUS_DIAMBIL,
        self::STATUS_PERJALANAN,
        self::STATUS_HAMPIR_SAMPAI,
        self::STATUS_TIBA,
    ];

    public const SUMBER_OSRM = 'osrm';

    public const SUMBER_PERKIRAAN = 'perkiraan';

    public const SUMBER_TANPA_PETA = 'tanpa_peta';

    protected $table = 'pengiriman_simulasi';

    protected $fillable = [
        'pesanan_id',
        'kurir_simulasi_id',
        'kendaraan',
        'lat_asal',
        'lng_asal',
        'lat_tujuan',
        'lng_tujuan',
        'rute',
        'sumber_rute',
        'jarak_meter',
        'durasi_detik',
        'mulai_pada',
        'status',
        'progres',
        'lat_terakhir',
        'lng_terakhir',
        'tiba_pada',
    ];

    protected $casts = [
        'lat_asal' => 'float',
        'lng_asal' => 'float',
        'lat_tujuan' => 'float',
        'lng_tujuan' => 'float',
        'rute' => 'array',
        'jarak_meter' => 'integer',
        'durasi_detik' => 'integer',
        'mulai_pada' => 'datetime',
        'progres' => 'integer',
        'lat_terakhir' => 'float',
        'lng_terakhir' => 'float',
        'tiba_pada' => 'datetime',
    ];

    public function pesanan(): BelongsTo
    {
        return $this->belongsTo(Pesanan::class, 'pesanan_id');
    }

    public function kurir(): BelongsTo
    {
        return $this->belongsTo(KurirSimulasi::class, 'kurir_simulasi_id');
    }
}
