<?php

namespace Tests\Feature;

use App\Models\Keranjang;
use App\Models\LogNotifikasiPembayaran;
use App\Models\Pembayaran;
use App\Models\Pesanan;
use App\Models\Produk;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Illuminate\Testing\TestResponse;
use Tests\TestCase;

class NotifikasiMidtransTest extends TestCase
{
    use RefreshDatabase;

    private const KUNCI_SERVER = 'SB-Mid-server-kunci-uji-lokal';

    private Pesanan $pesanan;

    private Pembayaran $pembayaran;

    private int $stokAwal;

    protected function setUp(): void
    {
        parent::setUp();

        $this->seed();
        Http::preventStrayRequests();
        config(['app.nama_server' => 'S2']);

        // Pesanan dibuat lewat checkout agar stok benar-benar terpotong
        $this->stokAwal = Produk::findOrFail(1)->stok;
        Keranjang::query()->delete();
        $this->withHeaders($this->headerPembeli());
        $this->postJson('/api/keranjang', ['produk_id' => 1, 'jumlah' => 1])->assertSuccessful();
        $id = $this->postJson('/api/checkout', [
            'kota_id' => 1,
            'kurir_id' => 1,
            'metode_pembayaran_id' => 1,
            'nama_penerima' => 'Ahmad Fauzi',
            'alamat_penerima' => 'Jl. Ijen No. 45, Klojen, Kota Malang',
        ], ['X-Kunci-Idempoten' => 'kunci-uji-webhook'])->assertCreated()->json('data.id');

        $this->pesanan = Pesanan::findOrFail($id);
        $this->pembayaran = Pembayaran::factory()->create([
            'pesanan_id' => $id,
            'order_id' => $this->pesanan->nomor_pesanan,
            'gross_amount' => $this->pesanan->total,
        ]);
    }

    /**
     * @param  array<string, mixed>  $timpa
     * @return array<string, mixed>
     */
    private function notifikasi(string $status, array $timpa = [], string $kunci = self::KUNCI_SERVER): array
    {
        $dasar = [
            'order_id' => $this->pesanan->nomor_pesanan,
            'transaction_status' => $status,
            'status_code' => '200',
            'gross_amount' => number_format($this->pesanan->total, 2, '.', ''),
            'payment_type' => 'bank_transfer',
            'fraud_status' => 'accept',
        ];
        $data = array_merge($dasar, $timpa);
        $data['signature_key'] = $timpa['signature_key']
            ?? hash('sha512', $data['order_id'].$data['status_code'].$data['gross_amount'].$kunci);

        return $data;
    }

    private function kirim(array $payload): TestResponse
    {
        return $this->withHeaders([])->postJson('/api/pembayaran/notifikasi', $payload);
    }

    private function statusPesanan(): string
    {
        return Pesanan::findOrFail($this->pesanan->id)->status;
    }

    public function test_signature_salah_ditolak_403_dan_tercatat(): void
    {
        $this->kirim($this->notifikasi('settlement', ['signature_key' => 'palsu']))->assertForbidden();

        $this->assertSame('menunggu_pembayaran', $this->statusPesanan());
        $this->assertDatabaseHas('log_notifikasi_pembayaran', [
            'order_id' => $this->pesanan->nomor_pesanan,
            'signature_valid' => false,
            'diproses' => false,
            'alasan' => 'signature_salah',
        ]);
    }

    public function test_signature_dengan_kunci_lain_ditolak(): void
    {
        $this->kirim($this->notifikasi('settlement', [], 'kunci-milik-orang-lain'))->assertForbidden();

        $this->assertSame('menunggu_pembayaran', $this->statusPesanan());
    }

    public function test_signature_memakai_signature_secret_key_bila_diisi(): void
    {
        config(['services.midtrans.signature_key' => 'kunci-tanda-tangan-uji']);

        $this->kirim($this->notifikasi('settlement'))->assertForbidden();
        $this->assertSame('menunggu_pembayaran', $this->statusPesanan());

        $this->kirim($this->notifikasi('settlement', [], 'kunci-tanda-tangan-uji'))->assertOk();
        $this->assertSame('dibayar', $this->statusPesanan());
    }

    public function test_notifikasi_uji_dashboard_dibalas_200_tanpa_mengubah_data(): void
    {
        $this->kirim($this->notifikasi('settlement', ['order_id' => 'payment_notif_test_M1_abc']))->assertOk();

        $this->assertSame('menunggu_pembayaran', $this->statusPesanan());
        $this->assertDatabaseHas('log_notifikasi_pembayaran', ['alasan' => 'notifikasi_uji', 'diproses' => false]);
    }

    public function test_pending_untuk_pesanan_batal_menutup_transaksi_midtrans(): void
    {
        Http::fake(['api.sandbox.midtrans.com/v2/*/cancel' => Http::response(['status_code' => '200'])]);
        Pesanan::whereKey($this->pesanan->id)->update(['status' => 'dibatalkan']);

        $this->kirim($this->notifikasi('pending'))->assertOk();

        Http::assertSentCount(1);
        $this->assertSame('cancel', $this->pembayaran->refresh()->status);
    }

    public function test_notifikasi_tanpa_kolom_wajib_ditolak(): void
    {
        $this->kirim(['order_id' => $this->pesanan->nomor_pesanan, 'transaction_status' => 'settlement'])
            ->assertForbidden();

        $this->assertSame('menunggu_pembayaran', $this->statusPesanan());
    }

    public function test_settlement_menandai_pesanan_dibayar(): void
    {
        $this->kirim($this->notifikasi('settlement'))
            ->assertOk()
            ->assertJsonPath('status', 'sukses');

        $this->assertSame('dibayar', $this->statusPesanan());
        $this->pembayaran->refresh();
        $this->assertSame('settlement', $this->pembayaran->status);
        $this->assertSame('bank_transfer', $this->pembayaran->jenis_pembayaran);
        $this->assertNotNull($this->pembayaran->dibayar_pada);
        $this->assertDatabaseHas('log_notifikasi_pembayaran', [
            'signature_valid' => true,
            'diproses' => true,
            'server' => 'S2',
        ]);
    }

    public function test_settlement_dua_kali_mengubah_data_sekali_dan_dicatat_dua_kali(): void
    {
        Carbon::setTestNow('2026-12-20 10:00:00');
        $this->kirim($this->notifikasi('settlement'))->assertOk();
        $dibayarPada = $this->pembayaran->fresh()->dibayar_pada;
        $stokSetelahBayar = Produk::findOrFail(1)->stok;

        Carbon::setTestNow('2026-12-20 10:05:00');
        $this->kirim($this->notifikasi('settlement'))->assertOk();

        $this->assertSame('dibayar', $this->statusPesanan());
        $this->assertTrue($dibayarPada->equalTo($this->pembayaran->fresh()->dibayar_pada));
        $this->assertSame($stokSetelahBayar, Produk::findOrFail(1)->stok);
        $this->assertSame(1, Pembayaran::count());

        $log = LogNotifikasiPembayaran::orderBy('id')->get();
        $this->assertCount(2, $log);
        $this->assertTrue($log[0]->diproses);
        $this->assertFalse($log[1]->diproses);
        $this->assertSame('ganda', $log[1]->alasan);

        Carbon::setTestNow();
    }

    public function test_nominal_tidak_cocok_ditolak(): void
    {
        $this->kirim($this->notifikasi('settlement', ['gross_amount' => '1000.00']))->assertStatus(422);

        $this->assertSame('menunggu_pembayaran', $this->statusPesanan());
        $this->assertDatabaseHas('log_notifikasi_pembayaran', ['alasan' => 'nominal_tidak_cocok']);
    }

    public function test_pesanan_tidak_dikenal_dibalas_404_dan_tercatat(): void
    {
        $this->kirim($this->notifikasi('settlement', ['order_id' => 'ZNV-TIDAK-ADA']))->assertNotFound();

        $this->assertDatabaseHas('log_notifikasi_pembayaran', [
            'order_id' => 'ZNV-TIDAK-ADA',
            'alasan' => 'pesanan_tidak_ada',
        ]);
    }

    public function test_expire_membatalkan_pesanan_dan_mengembalikan_stok_sekali(): void
    {
        $this->assertSame($this->stokAwal - 1, Produk::findOrFail(1)->stok);

        $this->kirim($this->notifikasi('expire', ['status_code' => '407']))->assertOk();
        $this->kirim($this->notifikasi('expire', ['status_code' => '407']))->assertOk();

        $this->assertSame('dibatalkan', $this->statusPesanan());
        $this->assertSame($this->stokAwal, Produk::findOrFail(1)->stok);
        $this->assertSame('expire', $this->pembayaran->fresh()->status);
        $this->assertSame(2, LogNotifikasiPembayaran::count());
    }

    public function test_pending_hanya_dicatat(): void
    {
        $this->kirim($this->notifikasi('pending', ['status_code' => '201']))->assertOk();

        $this->assertSame('menunggu_pembayaran', $this->statusPesanan());
        $this->assertDatabaseHas('log_notifikasi_pembayaran', ['alasan' => 'pending_dicatat', 'diproses' => false]);
    }

    public function test_pending_terlambat_tidak_membatalkan_pesanan_yang_sudah_dibayar(): void
    {
        $this->kirim($this->notifikasi('settlement'))->assertOk();
        $this->kirim($this->notifikasi('pending', ['status_code' => '201']))->assertOk();

        $this->assertSame('dibayar', $this->statusPesanan());
        $this->assertSame('settlement', $this->pembayaran->fresh()->status);
    }

    public function test_capture_dengan_fraud_challenge_tidak_menandai_dibayar(): void
    {
        $this->kirim($this->notifikasi('capture', ['payment_type' => 'credit_card', 'fraud_status' => 'challenge']))
            ->assertOk();

        $this->assertSame('menunggu_pembayaran', $this->statusPesanan());
    }

    public function test_capture_dengan_fraud_accept_menandai_dibayar(): void
    {
        $this->kirim($this->notifikasi('capture', ['payment_type' => 'credit_card']))->assertOk();

        $this->assertSame('dibayar', $this->statusPesanan());
    }

    public function test_settlement_untuk_pesanan_yang_sudah_dibatalkan_tidak_menghidupkannya_lagi(): void
    {
        $this->kirim($this->notifikasi('expire', ['status_code' => '407']))->assertOk();
        $this->kirim($this->notifikasi('settlement'))->assertOk();

        $this->assertSame('dibatalkan', $this->statusPesanan());
        $this->assertSame($this->stokAwal, Produk::findOrFail(1)->stok);
        $this->assertDatabaseHas('log_notifikasi_pembayaran', ['alasan' => 'pesanan_sudah_dibatalkan']);
    }

    public function test_notifikasi_dengan_konfirmasi_status_menolak_bila_midtrans_belum_settlement(): void
    {
        config(['services.midtrans.konfirmasi_status' => true]);
        Http::fake(['api.sandbox.midtrans.com/*' => Http::response([
            'status_code' => '201',
            'transaction_status' => 'pending',
            'gross_amount' => number_format($this->pesanan->total, 2, '.', ''),
        ])]);

        $this->kirim($this->notifikasi('settlement'))->assertStatus(503);

        $this->assertSame('menunggu_pembayaran', $this->statusPesanan());
        $this->assertDatabaseHas('log_notifikasi_pembayaran', ['alasan' => 'konfirmasi_gagal']);
    }

    public function test_notifikasi_dengan_konfirmasi_status_diterima_bila_midtrans_settlement(): void
    {
        config(['services.midtrans.konfirmasi_status' => true]);
        Http::fake(['api.sandbox.midtrans.com/*' => Http::response([
            'status_code' => '200',
            'transaction_status' => 'settlement',
            'gross_amount' => number_format($this->pesanan->total, 2, '.', ''),
        ])]);

        $this->kirim($this->notifikasi('settlement'))->assertOk();

        $this->assertSame('dibayar', $this->statusPesanan());
    }

    public function test_notifikasi_tidak_butuh_token_jwt(): void
    {
        $this->postJson('/api/pembayaran/notifikasi', $this->notifikasi('pending', ['status_code' => '201']))
            ->assertOk();
    }
}
