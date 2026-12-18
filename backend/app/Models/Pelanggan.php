<?php

namespace App\Models;

use Database\Factories\PelangganFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Foundation\Auth\User as Authenticatable;
use PHPOpenSourceSaver\JWTAuth\Contracts\JWTSubject;

class Pelanggan extends Authenticatable implements JWTSubject
{
    /** @use HasFactory<PelangganFactory> */
    use HasFactory;

    protected $table = 'pelanggan';

    protected $fillable = [
        'nama',
        'email',
        'password',
        'no_hp',
        'token_statis',
    ];

    /**
     * @var list<string>
     */
    protected $hidden = [
        'password',
        'token_statis',
    ];

    /**
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'password' => 'hashed',
        ];
    }

    public function getJWTIdentifier(): int
    {
        return $this->getKey();
    }

    /**
     * Klaim tambahan di dalam token: peran dipakai backend untuk otorisasi.
     *
     * @return array{peran: string}
     */
    public function getJWTCustomClaims(): array
    {
        return ['peran' => 'pembeli'];
    }

    public function keranjang(): HasMany
    {
        return $this->hasMany(Keranjang::class, 'pelanggan_id');
    }

    public function perangkat(): HasMany
    {
        return $this->hasMany(PerangkatPelanggan::class, 'pelanggan_id');
    }

    public function pesanan(): HasMany
    {
        return $this->hasMany(Pesanan::class, 'pelanggan_id');
    }
}
