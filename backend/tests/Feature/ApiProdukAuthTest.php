<?php

namespace Tests\Feature;

use App\Models\Produk;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class ApiProdukAuthTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        $this->seed();
    }

    private function sebagaiPembeli(): static
    {
        return $this->withHeaders($this->headerPembeli());
    }

    /**
     * @return array<string, mixed>
     */
    private function payloadProduk(Produk $produk, string $nama): array
    {
        return [
            'nama' => $nama,
            'merek' => $produk->merek,
            'harga' => $produk->harga,
            'stok' => $produk->stok,
            'berat_gram' => $produk->berat_gram,
            'garansi_bulan' => $produk->garansi_bulan,
            'kategori' => $produk->kategori,
            'deskripsi' => $produk->deskripsi,
        ];
    }

    public function test_token_pembeli_dapat_membaca_produk(): void
    {
        $this->sebagaiPembeli()
            ->getJson('/api/produk/1')
            ->assertOk()
            ->assertJsonPath('status', 'sukses');
    }

    public function test_produk_mengirimkan_url_gambar(): void
    {
        $this->sebagaiPembeli()
            ->getJson('/api/produk/1')
            ->assertOk()
            ->assertJsonPath('data.gambar_path', 'products/samsung.png')
            ->assertJsonPath(
                'data.gambar_url',
                rtrim((string) config('app.url'), '/').'/media/storage/products/samsung.png'
            );
    }

    public function test_semua_produk_memiliki_url_gambar(): void
    {
        $response = $this->sebagaiPembeli()
            ->getJson('/api/produk?per_halaman=50')
            ->assertOk();

        $produk = $response->json('data');
        $this->assertCount(15, $produk);

        foreach ($produk as $item) {
            $this->assertNotEmpty($item['gambar_path']);
            $this->assertNotEmpty($item['gambar_url']);
        }
    }

    public function test_gambar_produk_mendukung_cors_web(): void
    {
        Storage::fake('public');
        Storage::disk('public')
            ->put('products/samsung.png', 'gambar-uji');

        $response = $this->withHeader('Origin', 'http://localhost:3000')
            ->get('/media/storage/products/samsung.png')
            ->assertOk()
            ->assertHeader('Access-Control-Allow-Origin', '*');

        $this->assertSame('gambar-uji', $response->streamedContent());
    }

    public function test_mutasi_produk_tidak_tersedia_lewat_api(): void
    {
        $produk = Produk::findOrFail(1);
        $payload = $this->payloadProduk($produk, 'Tidak Boleh Diubah');

        $this->sebagaiPembeli()->postJson('/api/produk', $payload)->assertStatus(405);
        $this->sebagaiPembeli()->putJson('/api/produk/1', $payload)->assertStatus(405);
        $this->sebagaiPembeli()->deleteJson('/api/produk/1')->assertStatus(405);

        $this->assertSame($produk->nama, Produk::findOrFail(1)->nama);
        $this->assertNull(Produk::withTrashed()->find(1)->deleted_at);
    }

    public function test_produk_tanpa_token_ditolak(): void
    {
        $this->getJson('/api/produk')
            ->assertUnauthorized()
            ->assertJsonPath('status', 'gagal');
    }

    public function test_token_tidak_dikenal_ditolak(): void
    {
        $this->withHeader('Authorization', 'Bearer token-salah-2026')
            ->getJson('/api/produk')
            ->assertUnauthorized()
            ->assertJsonPath('status', 'gagal');
    }
}
