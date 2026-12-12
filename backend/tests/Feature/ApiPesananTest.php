<?php

namespace Tests\Feature;

use App\Models\Pelanggan;
use App\Models\Pesanan;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ApiPesananTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        $this->seed();
    }

    private function sebagaiPembeli(?string $token = null): static
    {
        return $this->withHeader(
            'Authorization',
            'Bearer '.($token ?? config('zenvora.token_pembeli'))
        );
    }

    public function test_rincian_pesanan_mengirimkan_url_gambar_produk(): void
    {
        $this->sebagaiPembeli()
            ->getJson('/api/pesanan/1')
            ->assertOk()
            ->assertJsonPath(
                'data.item.0.gambar_url',
                rtrim((string) config('app.url'), '/').'/media/storage/products/xiaomi.png'
            );
    }

    public function test_pembeli_dapat_mengonfirmasi_pembayaran_tunai(): void
    {
        // Pesanan seed #1 memakai transfer manual, yang kini wajib lewat
        // unggah bukti (lihat ApiBuktiBayarTest); di sini diuji jalur tunai.
        Pesanan::whereKey(1)->update(['metode_pembayaran_id' => 1]);

        $this->sebagaiPembeli()
            ->patchJson('/api/pesanan/1/status', ['status' => 'menunggu_konfirmasi'])
            ->assertOk()
            ->assertJsonPath('status', 'sukses')
            ->assertJsonPath('data.status', 'menunggu_konfirmasi');

        $this->assertSame('menunggu_konfirmasi', Pesanan::findOrFail(1)->status);
    }

    public function test_pembeli_tidak_dapat_menandai_pesanan_dibayar(): void
    {
        $this->sebagaiPembeli()
            ->patchJson('/api/pesanan/1/status', ['status' => 'dibayar'])
            ->assertForbidden()
            ->assertJsonPath('status', 'gagal');

        $this->assertSame('menunggu_pembayaran', Pesanan::findOrFail(1)->status);
    }

    public function test_pembeli_tidak_dapat_mengubah_pesanan_milik_pelanggan_lain(): void
    {
        Pelanggan::create([
            'id' => 2,
            'nama' => 'Pembeli Lain',
            'token_statis' => 'token-pembeli-lain-2026',
        ]);

        $this->sebagaiPembeli('token-pembeli-lain-2026')
            ->patchJson('/api/pesanan/1/status', ['status' => 'menunggu_konfirmasi'])
            ->assertNotFound();

        $this->assertSame('menunggu_pembayaran', Pesanan::findOrFail(1)->status);
    }
}
