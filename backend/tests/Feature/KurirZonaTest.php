<?php

namespace Tests\Feature;

use App\Models\Keranjang;
use App\Models\Pesanan;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Testing\TestResponse;
use Tests\TestCase;

class KurirZonaTest extends TestCase
{
    use RefreshDatabase;

    private const KOTA_MALANG = 1;

    private const KOTA_BATU = 3;

    private const KOTA_BANDUNG = 18;

    private const KOTA_MEDAN = 28;

    private const PRODUK_PONSEL = 1;

    private const PRODUK_TV_LG_50 = 8;

    protected function setUp(): void
    {
        parent::setUp();

        $this->seed();
        $this->withHeaders($this->headerPembeli());
        Keranjang::query()->delete();
    }

    private function isiKeranjang(int $produkId, int $jumlah): void
    {
        $this->postJson('/api/keranjang', ['produk_id' => $produkId, 'jumlah' => $jumlah])->assertSuccessful();
    }

    private function checkout(int $kotaId, int $kurirId): TestResponse
    {
        return $this->postJson('/api/checkout', [
            'kota_id' => $kotaId,
            'kurir_id' => $kurirId,
            'metode_pembayaran_id' => 1,
            'nama_penerima' => 'Ahmad Fauzi',
            'alamat_penerima' => 'Jl. Ijen No. 45, Klojen, Kota Malang',
        ], ['X-Kunci-Idempoten' => 'kunci-uji-zona-'.$kotaId.'-'.$kurirId]);
    }

    public function test_daftar_kota_menyertakan_zona_dari_kota_asal_malang(): void
    {
        $kota = collect($this->getJson('/api/kurir?opsi=kota')->assertOk()->json('data'))->keyBy('id');

        $this->assertSame('kota', $kota[self::KOTA_MALANG]['zona']);
        $this->assertSame('kota', $kota[self::KOTA_BATU]['zona']);
        $this->assertSame('jawa', $kota[self::KOTA_BANDUNG]['zona']);
        $this->assertSame('nusantara', $kota[self::KOTA_MEDAN]['zona']);
    }

    public function test_kurir_disaring_sesuai_zona_kota_tujuan(): void
    {
        $this->isiKeranjang(self::PRODUK_PONSEL, 1);

        $this->assertSame([1], collect($this->getJson('/api/kurir?kota_id='.self::KOTA_MALANG)->json('data'))->pluck('id')->all());
        $this->assertSame([2], collect($this->getJson('/api/kurir?kota_id='.self::KOTA_BANDUNG)->json('data'))->pluck('id')->all());
        $this->assertSame([3], collect($this->getJson('/api/kurir?kota_id='.self::KOTA_MEDAN)->json('data'))->pluck('id')->all());
    }

    public function test_kota_tidak_dikenal_ditolak(): void
    {
        $this->getJson('/api/kurir?kota_id=9999')->assertUnprocessable()->assertJsonPath('errors.kota_id.0', 'Kota tujuan tidak dikenal');
    }

    public function test_checkout_dengan_kurir_di_luar_zona_ditolak(): void
    {
        $this->isiKeranjang(self::PRODUK_PONSEL, 1);

        $this->checkout(self::KOTA_MEDAN, 1)
            ->assertUnprocessable()
            ->assertJsonValidationErrorFor('kurir_id', 'errors');

        $this->assertSame(0, Pesanan::where('kunci_idempoten', 'like', 'kunci-uji-zona-%')->count());
    }

    public function test_checkout_menyimpan_kota_dan_zona_tujuan(): void
    {
        $this->isiKeranjang(self::PRODUK_PONSEL, 1);

        $this->checkout(self::KOTA_BANDUNG, 2)
            ->assertCreated()
            ->assertJsonPath('data.kota_tujuan', 'Kota Bandung, Jawa Barat')
            ->assertJsonPath('data.zona_tujuan', 'jawa');
    }

    public function test_kurir_yang_melebihi_batas_berat_ditandai_tidak_bisa_dipakai(): void
    {
        $this->isiKeranjang(self::PRODUK_TV_LG_50, 2);

        $kurir = $this->getJson('/api/kurir?kota_id='.self::KOTA_MALANG)->assertOk()->json('data.0');

        $this->assertFalse($kurir['bisa_dipakai']);
        $this->assertSame(20000, $kurir['max_berat_gram']);
        $this->assertStringContainsString('melebihi batas 20 kg', $kurir['alasan']);
    }

    public function test_checkout_melebihi_batas_berat_ditolak_tanpa_mengubah_stok(): void
    {
        $this->isiKeranjang(self::PRODUK_TV_LG_50, 2);
        $jumlahPesananAwal = Pesanan::count();

        $this->checkout(self::KOTA_MALANG, 1)
            ->assertConflict()
            ->assertJsonPath('message', 'Total berat 25 kg melebihi batas 20 kg untuk Zenvora Kota. Kurangi jumlah barang.');

        $this->assertSame($jumlahPesananAwal, Pesanan::count());
        $this->assertSame(1, Keranjang::count());
    }

    public function test_berat_yang_sama_boleh_dikirim_kurir_berkapasitas_lebih_besar(): void
    {
        $this->isiKeranjang(self::PRODUK_TV_LG_50, 2);

        $this->checkout(self::KOTA_BANDUNG, 2)->assertCreated();
    }
}
