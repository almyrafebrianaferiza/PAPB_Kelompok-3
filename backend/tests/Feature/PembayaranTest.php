<?php

namespace Tests\Feature;

use App\Models\Pelanggan;
use App\Models\Pembayaran;
use App\Models\Pesanan;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class PembayaranTest extends TestCase
{
    use RefreshDatabase;

    private const URL_SNAP = 'app.sandbox.midtrans.com/snap/v1/transactions';

    protected function setUp(): void
    {
        parent::setUp();

        $this->seed();
        Http::preventStrayRequests();
    }

    private function snapBerhasil(): void
    {
        Http::fake([
            self::URL_SNAP => Http::response([
                'token' => 'snap-token-uji',
                'redirect_url' => 'https://app.sandbox.midtrans.com/snap/v4/redirection/snap-token-uji',
            ], 201),
        ]);
    }

    private function sebagaiPembeli(?Pelanggan $pelanggan = null): static
    {
        return $this->withHeaders($this->headerPembeli($pelanggan));
    }

    public function test_membatalkan_pesanan_membatalkan_transaksi_midtrans(): void
    {
        $this->snapBerhasil();
        Http::fake(['api.sandbox.midtrans.com/v2/*/cancel' => Http::response(['status_code' => '200'])]);
        $this->sebagaiPembeli()->postJson('/api/pesanan/1/bayar')->assertOk();

        $this->sebagaiPembeli()->patchJson('/api/pesanan/1/status', ['status' => 'dibatalkan'])->assertOk();

        Http::assertSent(fn (Request $permintaan) => str_ends_with($permintaan->url(), Pesanan::findOrFail(1)->nomor_pesanan.'/cancel'));
        $this->assertDatabaseHas('pembayaran', ['pesanan_id' => 1, 'status' => 'cancel']);
    }

    public function test_pesanan_tetap_batal_saat_midtrans_tidak_terjangkau(): void
    {
        $this->snapBerhasil();
        Http::fake(['api.sandbox.midtrans.com/v2/*/cancel' => fn () => throw new ConnectionException('putus')]);
        $this->sebagaiPembeli()->postJson('/api/pesanan/1/bayar')->assertOk();

        $this->sebagaiPembeli()->patchJson('/api/pesanan/1/status', ['status' => 'dibatalkan'])->assertOk();

        $this->assertSame('dibatalkan', Pesanan::findOrFail(1)->status);
        $this->assertDatabaseHas('pembayaran', ['pesanan_id' => 1, 'status' => 'pending']);
    }

    public function test_pembeli_mendapat_token_dan_url_bayar(): void
    {
        $this->snapBerhasil();

        $this->sebagaiPembeli()
            ->postJson('/api/pesanan/1/bayar')
            ->assertOk()
            ->assertJsonPath('status', 'sukses')
            ->assertJsonPath('data.snap_token', 'snap-token-uji')
            ->assertJsonPath('data.redirect_url', 'https://app.sandbox.midtrans.com/snap/v4/redirection/snap-token-uji');

        $pesanan = Pesanan::findOrFail(1);
        $this->assertDatabaseHas('pembayaran', [
            'pesanan_id' => 1,
            'order_id' => $pesanan->nomor_pesanan,
            'gross_amount' => $pesanan->total,
            'status' => 'pending',
        ]);
    }

    public function test_permintaan_ke_midtrans_memakai_kredensial_dan_total_yang_cocok(): void
    {
        $this->snapBerhasil();

        $this->sebagaiPembeli()->postJson('/api/pesanan/1/bayar')->assertOk();

        $pesanan = Pesanan::findOrFail(1);

        Http::assertSent(function (Request $permintaan) use ($pesanan) {
            $item = collect($permintaan['item_details']);

            return $permintaan->hasHeader('Authorization', 'Basic '.base64_encode('SB-Mid-server-kunci-uji-lokal:'))
                && $permintaan['transaction_details']['order_id'] === $pesanan->nomor_pesanan
                && $permintaan['transaction_details']['gross_amount'] === $pesanan->total
                && $item->sum(fn (array $i) => $i['price'] * $i['quantity']) === $pesanan->total
                && $item->every(fn (array $i) => strlen($i['name']) <= 50);
        });
    }

    public function test_dipanggil_dua_kali_hanya_satu_permintaan_ke_midtrans(): void
    {
        $this->snapBerhasil();

        $pertama = $this->sebagaiPembeli()->postJson('/api/pesanan/1/bayar')->assertOk();
        $kedua = $this->sebagaiPembeli()->postJson('/api/pesanan/1/bayar')->assertOk();

        $this->assertSame($pertama->json('data.snap_token'), $kedua->json('data.snap_token'));
        Http::assertSentCount(1);
        $this->assertSame(1, Pembayaran::count());
    }

    public function test_pesanan_milik_pelanggan_lain_tidak_ditemukan(): void
    {
        $this->snapBerhasil();
        $pembeliLain = Pelanggan::factory()->create(['id' => 2]);

        $this->sebagaiPembeli($pembeliLain)
            ->postJson('/api/pesanan/1/bayar')
            ->assertNotFound();

        Http::assertNothingSent();
        $this->assertSame(0, Pembayaran::count());
    }

    public function test_pesanan_yang_tidak_menunggu_pembayaran_ditolak_409(): void
    {
        $this->snapBerhasil();
        Pesanan::whereKey(1)->update(['status' => 'dibayar']);

        $this->sebagaiPembeli()
            ->postJson('/api/pesanan/1/bayar')
            ->assertConflict()
            ->assertJsonPath('status', 'gagal');

        Http::assertNothingSent();
    }

    public function test_midtrans_menolak_dibalas_502_tanpa_menyimpan_pembayaran(): void
    {
        Http::fake([self::URL_SNAP => Http::response(['error_messages' => ['gagal']], 401)]);

        $this->sebagaiPembeli()
            ->postJson('/api/pesanan/1/bayar')
            ->assertStatus(502)
            ->assertJsonPath('status', 'gagal');

        $this->assertSame(0, Pembayaran::count());
    }

    public function test_midtrans_tidak_terjangkau_dibalas_502(): void
    {
        Http::fake([self::URL_SNAP => fn () => throw new ConnectionException('putus')]);

        $this->sebagaiPembeli()
            ->postJson('/api/pesanan/1/bayar')
            ->assertStatus(502);

        $this->assertSame(0, Pembayaran::count());
    }

    public function test_tanpa_server_key_dibalas_502_tanpa_menghubungi_midtrans(): void
    {
        config(['services.midtrans.server_key' => '']);

        $this->sebagaiPembeli()
            ->postJson('/api/pesanan/1/bayar')
            ->assertStatus(502);

        Http::assertNothingSent();
    }

    public function test_bayar_tanpa_token_ditolak_401(): void
    {
        $this->postJson('/api/pesanan/1/bayar')->assertUnauthorized();
    }
}
