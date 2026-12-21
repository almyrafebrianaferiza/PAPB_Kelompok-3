<?php

namespace Tests\Feature;

use App\Models\Keranjang;
use App\Models\MetodePembayaran;
use App\Models\Pesanan;
use App\Models\Produk;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Testing\TestResponse;
use Tests\TestCase;

class ApiCheckoutIdempotenTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        $this->seed();
        $this->withHeaders($this->headerPembeli());
        Keranjang::query()->delete();
        $this->postJson('/api/keranjang', ['produk_id' => 1, 'jumlah' => 1])->assertSuccessful();
    }

    private function checkout(string $kunci): TestResponse
    {
        return $this->postJson('/api/checkout', [
            'kota_id' => 1,
            'kurir_id' => 1,
            'metode_pembayaran_id' => 1,
            'nama_penerima' => 'Ahmad Fauzi',
            'alamat_penerima' => 'Jl. Ijen No. 45, Klojen, Kota Malang',
        ], ['X-Kunci-Idempoten' => $kunci]);
    }

    public function test_kunci_yang_sama_hanya_membuat_satu_pesanan(): void
    {
        $jumlahAwal = Pesanan::count();

        $pertama = $this->checkout('kunci-uji-0001')->assertCreated();
        $kedua = $this->checkout('kunci-uji-0001')->assertCreated();

        $this->assertSame($pertama->json('data.id'), $kedua->json('data.id'));
        $this->assertSame($jumlahAwal + 1, Pesanan::count());
    }

    public function test_kunci_berbeda_tidak_menagih_keranjang_yang_sudah_diproses(): void
    {
        $jumlahAwal = Pesanan::count();

        $this->checkout('kunci-uji-0001')->assertCreated();
        $this->checkout('kunci-uji-0002')->assertUnprocessable();

        $this->assertSame($jumlahAwal + 1, Pesanan::count());
    }

    public function test_pembatalan_berkunci_aman_diulang(): void
    {
        $id = $this->checkout('kunci-uji-0001')->json('data.id');

        foreach (range(1, 2) as $percobaan) {
            $this->patchJson(
                "/api/pesanan/{$id}/status",
                ['status' => 'dibatalkan'],
                ['X-Kunci-Idempoten' => 'kunci-batal-0001']
            )->assertOk()->assertJsonPath('data.status', 'dibatalkan');
        }
    }

    public function test_pembatalan_ulang_tanpa_kunci_tetap_bentrok(): void
    {
        $id = $this->checkout('kunci-uji-0001')->json('data.id');

        $this->patchJson("/api/pesanan/{$id}/status", ['status' => 'dibatalkan'])->assertOk();
        $this->patchJson("/api/pesanan/{$id}/status", ['status' => 'dibatalkan'])->assertConflict();
    }

    public function test_pembeli_dapat_membatalkan_dan_stok_kembali(): void
    {
        $stokAwal = Produk::find(1)->stok;
        $id = $this->checkout('kunci-uji-0001')->json('data.id');
        $this->assertSame($stokAwal - 1, Produk::find(1)->stok);

        $this->patchJson("/api/pesanan/{$id}/status", ['status' => 'dibatalkan'])
            ->assertOk()->assertJsonPath('data.status', 'dibatalkan');

        $this->assertSame($stokAwal, Produk::find(1)->stok);
    }

    public function test_pembeli_dapat_menyelesaikan_pesanan_yang_sudah_dikirim(): void
    {
        $id = $this->checkout('kunci-uji-0001')->json('data.id');
        Pesanan::whereKey($id)->update(['status' => 'dikirim']);

        $this->patchJson("/api/pesanan/{$id}/status", ['status' => 'selesai'])
            ->assertOk()->assertJsonPath('data.status', 'selesai');
    }

    public function test_pembeli_tidak_dapat_menyelesaikan_pesanan_yang_belum_dikirim(): void
    {
        $id = $this->checkout('kunci-uji-0001')->json('data.id');

        $this->patchJson("/api/pesanan/{$id}/status", ['status' => 'selesai'])->assertConflict();
    }

    public function test_pembeli_tidak_dapat_memakai_status_milik_penjual(): void
    {
        $id = $this->checkout('kunci-uji-0001')->json('data.id');

        $this->patchJson("/api/pesanan/{$id}/status", ['status' => 'dikirim'])->assertForbidden();
    }

    public function test_metode_pembayaran_yang_tidak_aktif_ditolak(): void
    {
        MetodePembayaran::create(['id' => 2, 'kode' => 'transfer_manual', 'nama' => 'Transfer Manual', 'aktif' => false]);

        $this->postJson('/api/checkout', [
            'kota_id' => 1,
            'kurir_id' => 1,
            'metode_pembayaran_id' => 2,
            'nama_penerima' => 'Ahmad Fauzi',
            'alamat_penerima' => 'Jl. Ijen No. 45, Klojen, Kota Malang',
        ], ['X-Kunci-Idempoten' => 'kunci-uji-metode'])
            ->assertUnprocessable()
            ->assertJsonStructure(['errors' => ['metode_pembayaran_id']]);
    }
}
