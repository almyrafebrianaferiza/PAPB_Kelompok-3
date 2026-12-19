<?php

namespace Tests\Feature;

use App\Exceptions\BentrokException;
use App\Models\Pelanggan;
use App\Models\Pesanan;
use App\Services\ServisPesanan;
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

    private function sebagaiPembeli(?Pelanggan $pelanggan = null): static
    {
        return $this->withHeaders($this->headerPembeli($pelanggan));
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

    public function test_rincian_pesanan_memuat_riwayat_status_berurutan(): void
    {
        $this->sebagaiPembeli()
            ->patchJson('/api/pesanan/1/status', ['status' => 'dibatalkan'])
            ->assertOk();

        $this->sebagaiPembeli()
            ->getJson('/api/pesanan/1')
            ->assertOk()
            ->assertJsonPath('data.riwayat_status.0.status_ke', 'menunggu_pembayaran')
            ->assertJsonPath('data.riwayat_status.1.status_ke', 'dibatalkan')
            ->assertJsonPath('data.riwayat_status.1.oleh', 'pembeli')
            ->assertJsonPath('data.pembayaran', null);
    }

    public function test_pembeli_dapat_membatalkan_pesanan_yang_belum_dibayar(): void
    {
        $this->sebagaiPembeli()
            ->patchJson('/api/pesanan/1/status', ['status' => 'dibatalkan'])
            ->assertOk()
            ->assertJsonPath('status', 'sukses')
            ->assertJsonPath('data.status', 'dibatalkan');

        $this->assertSame('dibatalkan', Pesanan::findOrFail(1)->status);
    }

    public function test_pembeli_tidak_dapat_lagi_mengonfirmasi_pembayaran_sendiri(): void
    {
        $this->sebagaiPembeli()
            ->patchJson('/api/pesanan/1/status', ['status' => 'menunggu_konfirmasi'])
            ->assertForbidden();

        $this->assertSame('menunggu_pembayaran', Pesanan::findOrFail(1)->status);
    }

    public function test_rincian_pesanan_tidak_menawarkan_status_dibayar(): void
    {
        $this->sebagaiPembeli()
            ->getJson('/api/pesanan/1')
            ->assertOk()
            ->assertJsonPath('data.status_berikutnya', ['dibatalkan'])
            ->assertJsonMissingPath('data.rekening_tujuan')
            ->assertJsonMissingPath('data.ada_bukti_bayar');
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
        $pembeliLain = Pelanggan::factory()->create(['id' => 2]);

        $this->sebagaiPembeli($pembeliLain)
            ->patchJson('/api/pesanan/1/status', ['status' => 'dibatalkan'])
            ->assertNotFound();

        $this->assertSame('menunggu_pembayaran', Pesanan::findOrFail(1)->status);
    }

    public function test_servis_menolak_status_dibayar_kecuali_dari_gateway(): void
    {
        $servis = app(ServisPesanan::class);

        try {
            $servis->ubahStatus(1, 'dibayar');
            $this->fail('Status dibayar seharusnya ditolak tanpa pihak gateway');
        } catch (BentrokException) {
            $this->assertSame('menunggu_pembayaran', Pesanan::findOrFail(1)->status);
        }

        $servis->ubahStatus(1, 'dibayar', oleh: ServisPesanan::OLEH_GATEWAY);

        $this->assertSame('dibayar', Pesanan::findOrFail(1)->status);
    }
}
