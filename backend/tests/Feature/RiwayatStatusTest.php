<?php

namespace Tests\Feature;

use App\Models\Keranjang;
use App\Models\Pesanan;
use App\Models\RiwayatStatusPesanan;
use App\Services\ServisPesanan;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RiwayatStatusTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        $this->seed();
    }

    public function test_checkout_mencatat_satu_baris_status_awal(): void
    {
        Keranjang::query()->delete();
        $this->withHeaders($this->headerPembeli());
        $this->postJson('/api/keranjang', ['produk_id' => 1, 'jumlah' => 1])->assertSuccessful();

        $id = $this->postJson('/api/checkout', [
            'kota_id' => 1,
            'kurir_id' => 1,
            'metode_pembayaran_id' => 1,
            'nama_penerima' => 'Ahmad Fauzi',
            'alamat_penerima' => 'Jl. Ijen No. 45, Klojen, Kota Malang',
        ], ['X-Kunci-Idempoten' => 'kunci-uji-riwayat'])->assertCreated()->json('data.id');

        $riwayat = Pesanan::findOrFail($id)->riwayatStatus;

        $this->assertCount(1, $riwayat);
        $this->assertNull($riwayat[0]->status_dari);
        $this->assertSame('menunggu_pembayaran', $riwayat[0]->status_ke);
        $this->assertSame('pembeli', $riwayat[0]->oleh);
    }

    public function test_setiap_perubahan_status_menambah_satu_baris(): void
    {
        $servis = app(ServisPesanan::class);
        $awal = RiwayatStatusPesanan::where('pesanan_id', 1)->count();

        $servis->ubahStatus(1, 'dibayar', oleh: ServisPesanan::OLEH_GATEWAY);
        $servis->ubahStatus(1, 'diproses', oleh: 'admin');

        $riwayat = Pesanan::findOrFail(1)->riwayatStatus;

        $this->assertCount($awal + 2, $riwayat);
        $this->assertSame(['dibayar', 'diproses'], [$riwayat->last()->status_dari, $riwayat->last()->status_ke]);
        $this->assertSame('admin', $riwayat->last()->oleh);
    }

    public function test_perubahan_yang_ditolak_tidak_dicatat(): void
    {
        $awal = RiwayatStatusPesanan::count();

        $this->withSession(['admin_terautentikasi' => true])
            ->post('/admin/pesanan/1/status', ['status' => 'selesai'])
            ->assertSessionHasErrors('status');

        $this->assertSame($awal, RiwayatStatusPesanan::count());
    }

    public function test_rincian_admin_menampilkan_riwayat_status(): void
    {
        $this->withSession(['admin_terautentikasi' => true])
            ->get('/admin/pesanan/1')
            ->assertOk()
            ->assertSee('Riwayat Status')
            ->assertSee('Sistem');
    }
}
