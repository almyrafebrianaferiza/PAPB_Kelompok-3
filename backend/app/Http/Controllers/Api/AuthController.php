<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\DaftarRequest;
use App\Http\Requests\MasukRequest;
use App\Http\Requests\UbahProfilRequest;
use App\Models\Pelanggan;
use App\Support\Respons;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Auth;
use PHPOpenSourceSaver\JWTAuth\JWTGuard;

class AuthController extends Controller
{
    /**
     * POST /api/auth/daftar (publik): membuat akun pembeli lalu langsung masuk.
     */
    public function daftar(DaftarRequest $request): JsonResponse
    {
        $pelanggan = Pelanggan::create($request->safe()->only(['nama', 'email', 'password', 'no_hp']));

        return Respons::sukses($this->dataToken($this->guard()->login($pelanggan), $pelanggan), 'Akun berhasil dibuat', 201);
    }

    /**
     * POST /api/auth/masuk (publik): menukar email dan kata sandi dengan JWT.
     */
    public function masuk(MasukRequest $request): JsonResponse
    {
        $token = $this->guard()->attempt($request->safe()->only(['email', 'password']));

        if (! $token) {
            return Respons::gagal('Email atau kata sandi salah', 401);
        }

        return Respons::sukses($this->dataToken($token, $this->guard()->user()), 'Berhasil masuk');
    }

    /**
     * GET /api/auth/saya: profil pembeli pemilik token.
     */
    public function saya(): JsonResponse
    {
        return Respons::sukses($this->dataPelanggan($this->guard()->user()), 'Profil berhasil diambil');
    }

    /**
     * PATCH /api/auth/saya: mengubah nama (dan nomor HP) pembeli pemilik token.
     */
    public function ubahProfil(UbahProfilRequest $request): JsonResponse
    {
        $pelanggan = $this->guard()->user();
        $pelanggan->update($request->safe()->only(['nama', 'no_hp']));

        return Respons::sukses($this->dataPelanggan($pelanggan), 'Profil berhasil diperbarui');
    }

    /**
     * POST /api/auth/keluar: mencabut token yang sedang dipakai.
     */
    public function keluar(): JsonResponse
    {
        $this->guard()->logout();

        return Respons::sukses(null, 'Berhasil keluar');
    }

    /**
     * POST /api/auth/segarkan: menerbitkan token baru dan mencabut yang lama.
     */
    public function segarkan(): JsonResponse
    {
        $token = $this->guard()->refresh();

        return Respons::sukses($this->dataToken($token, $this->guard()->user()), 'Token berhasil diperbarui');
    }

    private function guard(): JWTGuard
    {
        /** @var JWTGuard $guard */
        $guard = Auth::guard('api');

        return $guard;
    }

    /**
     * @return array{token: string, tipe: string, kedaluwarsa_detik: int, pelanggan: array<string, mixed>}
     */
    private function dataToken(string $token, Pelanggan $pelanggan): array
    {
        return [
            'token' => $token,
            'tipe' => 'bearer',
            'kedaluwarsa_detik' => $this->guard()->factory()->getTTL() * 60,
            'pelanggan' => $this->dataPelanggan($pelanggan),
        ];
    }

    /**
     * @return array{id: int, nama: string, email: string|null, no_hp: string|null}
     */
    private function dataPelanggan(Pelanggan $pelanggan): array
    {
        return [
            'id' => $pelanggan->id,
            'nama' => $pelanggan->nama,
            'email' => $pelanggan->email,
            'no_hp' => $pelanggan->no_hp,
        ];
    }
}
