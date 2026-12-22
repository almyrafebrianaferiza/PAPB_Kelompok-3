<?php

namespace Tests\Feature;

use App\Models\Keranjang;
use App\Models\Pelanggan;
use App\Models\PengirimanSimulasi;
use App\Models\Pesanan;
use App\Models\RiwayatStatusPesanan;
use App\Services\ServisPesanan;
use App\Services\ServisSimulasiPengiriman;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Illuminate\Testing\TestResponse;
use Tests\TestCase;

class SimulasiPengirimanTest extends TestCase
{
    use RefreshDatabase;

    /** Titik penerima uji: Jl. Ijen, Klojen, Kota Malang. */
    private const LAT_TUJUAN = -7.9719;

    private const LNG_TUJUAN = 112.6219;

    protected function setUp(): void
    {
        parent::setUp();

        $this->seed();
    }

    /**
     * Pesanan contoh 1 (milik pembeli seeder) dimajukan sampai dikirim.
     */
    private function kirimPesanan(bool $denganKoordinat = true): Pesanan
    {
        Pesanan::whereKey(1)->update([
            'status' => 'diproses',
            'zona_tujuan' => 'kota',
            'kota_tujuan' => 'Kota Malang, Jawa Timur',
            'lat_penerima' => $denganKoordinat ? self::LAT_TUJUAN : null,
            'lng_penerima' => $denganKoordinat ? self::LNG_TUJUAN : null,
        ]);

        return app(ServisPesanan::class)->ubahStatus(1, 'dikirim', oleh: 'admin');
    }

    private function bukaLacak(int $id = 1): TestResponse
    {
        return $this->withHeaders($this->headerPembeli())->getJson("/api/pesanan/{$id}/lacak");
    }

    public function test_checkout_menyimpan_titik_lokasi_dari_peta(): void
    {
        Keranjang::query()->delete();
        $this->withHeaders($this->headerPembeli());
        $this->postJson('/api/keranjang', ['produk_id' => 1, 'jumlah' => 1])->assertSuccessful();

        $respons = $this->postJson('/api/checkout', [
            'kota_id' => 1,
            'kurir_id' => 1,
            'metode_pembayaran_id' => 1,
            'nama_penerima' => 'Ahmad Fauzi',
            'alamat_penerima' => 'Jl. Ijen No. 45, Klojen, Kota Malang',
            'lat_penerima' => self::LAT_TUJUAN,
            'lng_penerima' => self::LNG_TUJUAN,
        ], ['X-Kunci-Idempoten' => 'kunci-uji-peta'])->assertCreated();

        $this->assertEqualsWithDelta(self::LAT_TUJUAN, $respons->json('data.lat_penerima'), 0.000001);

        $pesanan = Pesanan::findOrFail($respons->json('data.id'));
        $this->assertEqualsWithDelta(self::LAT_TUJUAN, $pesanan->lat_penerima, 0.000001);
        $this->assertEqualsWithDelta(self::LNG_TUJUAN, $pesanan->lng_penerima, 0.000001);
    }

    public function test_checkout_tanpa_titik_tetap_berhasil(): void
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
        ], ['X-Kunci-Idempoten' => 'kunci-uji-manual'])->assertCreated()->json('data.id');

        $this->assertNull(Pesanan::findOrFail($id)->lat_penerima);
    }

    public function test_checkout_menolak_titik_di_luar_indonesia_atau_tidak_lengkap(): void
    {
        $data = [
            'kota_id' => 1,
            'kurir_id' => 1,
            'metode_pembayaran_id' => 1,
            'nama_penerima' => 'Ahmad Fauzi',
            'alamat_penerima' => 'Jl. Ijen No. 45, Klojen, Kota Malang',
        ];
        $this->withHeaders($this->headerPembeli());

        $this->postJson('/api/checkout', $data + ['lat_penerima' => 51.5, 'lng_penerima' => -0.12], ['X-Kunci-Idempoten' => 'k1'])
            ->assertStatus(422)
            ->assertJsonPath('errors.lat_penerima.0', 'Titik lokasi harus berada di wilayah Indonesia');

        $this->postJson('/api/checkout', $data + ['lat_penerima' => self::LAT_TUJUAN], ['X-Kunci-Idempoten' => 'k2'])
            ->assertStatus(422)
            ->assertJsonValidationErrorFor('lng_penerima', 'errors');
    }

    public function test_status_dikirim_memulai_simulasi_dengan_rute_perkiraan_bila_osrm_mati(): void
    {
        $this->kirimPesanan();

        $simulasi = PengirimanSimulasi::where('pesanan_id', 1)->firstOrFail();

        $this->assertSame(PengirimanSimulasi::SUMBER_PERKIRAAN, $simulasi->sumber_rute);
        $this->assertSame('motor', $simulasi->kendaraan);
        $rute = $simulasi->rute;
        $this->assertGreaterThan(10, count($rute));
        $this->assertEqualsWithDelta(config('pengiriman.toko.lat'), $rute[0][0], 0.000001);
        $this->assertEqualsWithDelta(self::LAT_TUJUAN, end($rute)[0], 0.000001);
        $this->assertGreaterThan(0, $simulasi->jarak_meter);
    }

    public function test_rute_diambil_dari_osrm_bila_tersedia(): void
    {
        config(['pengiriman.layanan.rute_url' => 'https://osrm.uji']);
        Http::fake([
            'osrm.uji/*' => Http::response([
                'code' => 'Ok',
                'routes' => [[
                    'distance' => 5400.5,
                    'geometry' => ['coordinates' => [
                        [112.6136713, -7.9367275],
                        [112.6150, -7.9500],
                        [112.6200, -7.9650],
                        [self::LNG_TUJUAN, self::LAT_TUJUAN],
                    ]],
                ]],
            ]),
        ]);

        $this->kirimPesanan();
        $simulasi = PengirimanSimulasi::where('pesanan_id', 1)->firstOrFail();

        $this->assertSame(PengirimanSimulasi::SUMBER_OSRM, $simulasi->sumber_rute);
        $this->assertSame(5401, $simulasi->jarak_meter);
        $this->assertSame([-7.95, 112.615], $simulasi->rute[1]);
    }

    public function test_kurir_bergerak_sepanjang_rute_dan_tahap_tercatat_sekali(): void
    {
        $this->kirimPesanan();
        $durasi = PengirimanSimulasi::where('pesanan_id', 1)->value('durasi_detik');

        $awal = $this->bukaLacak()->assertOk()
            ->assertJsonPath('data.label', ServisSimulasiPengiriman::LABEL)
            ->assertJsonPath('data.tersedia', true)
            ->assertJsonPath('data.perjalanan.status', 'diambil')
            ->assertJsonPath('data.toko.nama', 'Zenvora Official Store');
        $posisiAwal = $awal->json('data.perjalanan.posisi');

        $this->travel((int) ($durasi * 0.5))->seconds();
        $tengah = $this->bukaLacak()->assertJsonPath('data.perjalanan.status', 'perjalanan');
        $this->assertNotEquals($posisiAwal, $tengah->json('data.perjalanan.posisi'));
        $this->assertEqualsWithDelta(50, $tengah->json('data.perjalanan.progres'), 1);

        $this->travel((int) ($durasi * 0.45))->seconds();
        $this->bukaLacak()->assertJsonPath('data.perjalanan.status', 'hampir_sampai');

        $this->travel($durasi)->seconds();
        $akhir = $this->bukaLacak()
            ->assertJsonPath('data.perjalanan.status', 'tiba')
            ->assertJsonPath('data.perjalanan.progres', 100)
            ->assertJsonPath('data.linimasa.4.selesai', true);
        $this->assertEqualsWithDelta(self::LAT_TUJUAN, $akhir->json('data.perjalanan.posisi.lat'), 0.000001);

        // Dibuka berkali-kali: tiap tahap tetap hanya satu baris riwayat.
        $this->bukaLacak();
        $this->bukaLacak();
        $catatan = RiwayatStatusPesanan::where('pesanan_id', 1)->where('oleh', 'simulasi')->pluck('catatan');
        $this->assertCount(4, $catatan);

        // Status pesanan tetap dikirim sampai pembeli mengonfirmasi.
        $this->assertSame('dikirim', Pesanan::findOrFail(1)->status);
    }

    public function test_posisi_tetap_saat_halaman_dibuka_ulang(): void
    {
        $this->kirimPesanan();
        $durasi = PengirimanSimulasi::where('pesanan_id', 1)->value('durasi_detik');
        $this->travel((int) ($durasi * 0.3))->seconds();
        $this->freezeTime();

        $pertama = $this->bukaLacak()->json('data.perjalanan');
        $kedua = $this->bukaLacak()->json('data.perjalanan');

        $this->assertSame($pertama['posisi'], $kedua['posisi']);
        $this->assertSame($pertama['mulai_pada'], $kedua['mulai_pada']);
        $this->assertGreaterThan(0, $kedua['progres']);
        $this->assertSame(1, PengirimanSimulasi::count());
    }

    public function test_perintah_terjadwal_memajukan_simulasi_yang_tidak_dibuka(): void
    {
        $this->kirimPesanan();
        $durasi = PengirimanSimulasi::where('pesanan_id', 1)->value('durasi_detik');
        $this->travel($durasi + 5)->seconds();

        $this->artisan('simulasi:perbarui')->assertSuccessful();

        $simulasi = PengirimanSimulasi::where('pesanan_id', 1)->firstOrFail();
        $this->assertSame(PengirimanSimulasi::STATUS_TIBA, $simulasi->status);
        $this->assertSame(100, $simulasi->progres);
        $this->assertNotNull($simulasi->tiba_pada);
    }

    public function test_pesanan_tanpa_koordinat_tetap_bisa_dilacak_tanpa_peta(): void
    {
        $this->kirimPesanan(denganKoordinat: false);

        $this->bukaLacak()->assertOk()
            ->assertJsonPath('data.tersedia', true)
            ->assertJsonPath('data.tujuan', null)
            ->assertJsonPath('data.perjalanan.sumber_rute', PengirimanSimulasi::SUMBER_TANPA_PETA)
            ->assertJsonPath('data.perjalanan.posisi', null)
            ->assertJsonPath('data.perjalanan.rute', []);
    }

    public function test_pesanan_belum_dikirim_belum_bisa_dilacak(): void
    {
        $this->bukaLacak(2)->assertOk()
            ->assertJsonPath('data.tersedia', false)
            ->assertJsonPath('data.perjalanan', null)
            ->assertJsonPath('data.linimasa.0.kunci', 'dikemas');

        $this->assertSame(0, PengirimanSimulasi::count());
    }

    public function test_pesanan_selesai_ditampilkan_tiba(): void
    {
        $this->kirimPesanan();
        app(ServisPesanan::class)->ubahStatus(1, 'selesai', oleh: 'pembeli');

        $this->bukaLacak()
            ->assertJsonPath('data.perjalanan.status', 'tiba')
            ->assertJsonPath('data.linimasa.4.keterangan', 'Dikonfirmasi oleh pembeli');
    }

    public function test_lacak_pesanan_orang_lain_atau_tanpa_token_ditolak(): void
    {
        $this->kirimPesanan();

        $this->withHeaders($this->headerPembeli(Pelanggan::factory()->create()))
            ->getJson('/api/pesanan/1/lacak')
            ->assertNotFound();

        $this->flushHeaders()->getJson('/api/pesanan/1/lacak')->assertUnauthorized();
    }

    public function test_admin_melihat_peta_simulasi_pada_rincian_pesanan(): void
    {
        $this->kirimPesanan();

        $this->withSession(['admin_terautentikasi' => true])
            ->get(route('admin.pesanan.show', 1))
            ->assertOk()
            ->assertSee('Lacak Kurir')
            ->assertSee('Simulasi Pengiriman')
            ->assertSee('id="peta-simulasi"', false);
    }

    public function test_admin_tidak_melihat_peta_sebelum_pesanan_dikirim(): void
    {
        $this->withSession(['admin_terautentikasi' => true])
            ->get(route('admin.pesanan.show', 1))
            ->assertOk()
            ->assertDontSee('peta-simulasi');

        $this->assertDatabaseCount('pengiriman_simulasi', 0);
    }
}
