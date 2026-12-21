<?php

namespace Tests\Feature;

use App\Enums\StatusPesanan;
use App\Models\Pesanan;
use App\Services\ServisPesanan;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class AdminPesananTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        $this->seed();
    }

    private function sebagaiAdmin(): static
    {
        return $this->withSession(['admin_terautentikasi' => true]);
    }

    public function test_tamu_tidak_dapat_melihat_daftar_pesanan(): void
    {
        $this->get(route('admin.pesanan.index'))->assertRedirect(route('admin.masuk'));
    }

    public function test_daftar_pesanan_dapat_dibuka_dan_difilter(): void
    {
        $this->sebagaiAdmin()
            ->get(route('admin.pesanan.index'))
            ->assertOk()
            ->assertSee('Pesanan Masuk')
            ->assertSee('ZNV-20261106-00001');

        $this->sebagaiAdmin()
            ->get(route('admin.pesanan.index', ['status' => StatusPesanan::Selesai->value]))
            ->assertOk()
            ->assertSee('ZNV-20261106-00003')
            ->assertDontSee('ZNV-20261106-00001');
    }

    public function test_rincian_pesanan_menampilkan_nomor_seri(): void
    {
        $unit = Pesanan::findOrFail(2)->detail()->first()->unit()->firstOrFail();

        $this->sebagaiAdmin()
            ->get(route('admin.pesanan.show', 2))
            ->assertOk()
            ->assertSee('ZNV-20261106-00002')
            ->assertSee($unit->nomor_seri);
    }

    public function test_transisi_status_sah_diproses(): void
    {
        Pesanan::whereKey(1)->update(['status' => StatusPesanan::Dibayar->value]);

        $this->sebagaiAdmin()
            ->post(route('admin.pesanan.status', 1), ['status' => StatusPesanan::Diproses->value])
            ->assertRedirect()
            ->assertSessionHasNoErrors();

        $this->assertSame(StatusPesanan::Diproses->value, Pesanan::findOrFail(1)->status);
    }

    public function test_admin_tidak_dapat_menandai_pesanan_dibayar(): void
    {
        $this->sebagaiAdmin()
            ->from(route('admin.pesanan.show', 1))
            ->post(route('admin.pesanan.status', 1), ['status' => StatusPesanan::Dibayar->value])
            ->assertRedirect(route('admin.pesanan.show', 1))
            ->assertSessionHasErrors('status');

        $this->assertSame(StatusPesanan::MenungguPembayaran->value, Pesanan::findOrFail(1)->status);
    }

    public function test_rincian_admin_tidak_menawarkan_aksi_dibayar(): void
    {
        $this->sebagaiAdmin()
            ->get(route('admin.pesanan.show', 1))
            ->assertOk()
            ->assertDontSee('Konfirmasi Pembayaran')
            ->assertSee('Batalkan Pesanan');
    }

    public function test_transisi_status_tidak_sah_ditolak(): void
    {
        $this->sebagaiAdmin()
            ->from(route('admin.pesanan.show', 1))
            ->post(route('admin.pesanan.status', 1), ['status' => StatusPesanan::Selesai->value])
            ->assertRedirect(route('admin.pesanan.show', 1))
            ->assertSessionHasErrors('status');

        $this->assertSame(StatusPesanan::MenungguPembayaran->value, Pesanan::findOrFail(1)->status);
    }

    public function test_input_resi_memindahkan_pesanan_ke_dikirim(): void
    {
        $this->sebagaiAdmin()
            ->post(route('admin.pesanan.status', 2), ['status' => StatusPesanan::Diproses->value])
            ->assertSessionHasNoErrors();

        $this->sebagaiAdmin()
            ->post(route('admin.pesanan.resi', 2), ['nomor_resi' => 'JNE1234567890'])
            ->assertSessionHasNoErrors();

        $pesanan = Pesanan::findOrFail(2);

        $this->assertSame(StatusPesanan::Dikirim->value, $pesanan->status);
        $this->assertSame('JNE1234567890', $pesanan->nomor_resi);
    }

    public function test_resi_ditolak_jika_status_belum_diproses(): void
    {
        $this->sebagaiAdmin()
            ->from(route('admin.pesanan.show', 1))
            ->post(route('admin.pesanan.resi', 1), ['nomor_resi' => 'JNE000'])
            ->assertRedirect(route('admin.pesanan.show', 1))
            ->assertSessionHasErrors('nomor_resi');

        $this->assertNull(Pesanan::findOrFail(1)->nomor_resi);
    }

    public function test_posisi_paket_masuk_linimasa_tanpa_mengubah_status(): void
    {
        Pesanan::whereKey(2)->update(['status' => StatusPesanan::Dikirim->value]);

        $this->sebagaiAdmin()
            ->post(route('admin.pesanan.posisi', 2), ['catatan' => '  Paket tiba di hub Surabaya  '])
            ->assertSessionHasNoErrors();

        $pesanan = Pesanan::findOrFail(2);
        $riwayat = $pesanan->riwayatStatus->last();

        $this->assertSame(StatusPesanan::Dikirim->value, $pesanan->status);
        $this->assertSame('dikirim', $riwayat->status_dari);
        $this->assertSame('dikirim', $riwayat->status_ke);
        $this->assertSame('admin', $riwayat->oleh);
        $this->assertSame('Paket tiba di hub Surabaya', $riwayat->catatan);

        $this->sebagaiAdmin()
            ->get(route('admin.pesanan.show', 2))
            ->assertSee('Paket tiba di hub Surabaya');
    }

    public function test_posisi_paket_ditolak_bila_pesanan_belum_dikirim(): void
    {
        $jumlahAwal = Pesanan::findOrFail(1)->riwayatStatus()->count();

        $this->sebagaiAdmin()
            ->post(route('admin.pesanan.posisi', 1), ['catatan' => 'Paket tiba di hub Surabaya'])
            ->assertSessionHasErrors('catatan');

        $this->sebagaiAdmin()
            ->post(route('admin.pesanan.posisi', 1), ['catatan' => ''])
            ->assertSessionHasErrors('catatan');

        $this->assertSame($jumlahAwal, Pesanan::findOrFail(1)->riwayatStatus()->count());
    }

    public function test_foto_bukti_sampai_tersimpan_dan_tampil_di_api(): void
    {
        Storage::fake('public');
        Pesanan::whereKey(2)->update(['status' => StatusPesanan::Dikirim->value]);

        $this->sebagaiAdmin()
            ->post(route('admin.pesanan.foto-bukti', 2), ['foto' => UploadedFile::fake()->image('bukti.jpg', 800, 600)])
            ->assertSessionHasNoErrors();

        $pesanan = Pesanan::findOrFail(2);
        Storage::disk('public')->assertExists($pesanan->foto_bukti_sampai);
        $this->assertStringStartsWith('bukti-sampai/', $pesanan->foto_bukti_sampai);
        $this->assertSame(ServisPesanan::CATATAN_PAKET_SAMPAI, $pesanan->riwayatStatus->last()->catatan);

        $this->withHeaders($this->headerPembeli($pesanan->pelanggan))
            ->getJson('/api/pesanan/2')
            ->assertOk()
            ->assertJsonPath('data.foto_bukti_url', url('/media/storage/'.$pesanan->foto_bukti_sampai));

        $this->get('/media/storage/'.$pesanan->foto_bukti_sampai)->assertOk();
    }

    public function test_mengganti_foto_bukti_menghapus_foto_lama_tanpa_baris_linimasa_baru(): void
    {
        Storage::fake('public');
        Pesanan::whereKey(2)->update(['status' => StatusPesanan::Dikirim->value]);

        $this->sebagaiAdmin()->post(route('admin.pesanan.foto-bukti', 2), ['foto' => UploadedFile::fake()->image('a.jpg')]);
        $fotoLama = Pesanan::findOrFail(2)->foto_bukti_sampai;
        $jumlahRiwayat = Pesanan::findOrFail(2)->riwayatStatus()->count();

        $this->sebagaiAdmin()->post(route('admin.pesanan.foto-bukti', 2), ['foto' => UploadedFile::fake()->image('b.jpg')]);

        $pesanan = Pesanan::findOrFail(2);
        $this->assertNotSame($fotoLama, $pesanan->foto_bukti_sampai);
        Storage::disk('public')->assertMissing($fotoLama);
        Storage::disk('public')->assertExists($pesanan->foto_bukti_sampai);
        $this->assertSame($jumlahRiwayat, $pesanan->riwayatStatus()->count());
    }

    public function test_foto_bukti_ditolak_bila_pesanan_belum_dikirim(): void
    {
        Storage::fake('public');

        $this->sebagaiAdmin()
            ->post(route('admin.pesanan.foto-bukti', 1), ['foto' => UploadedFile::fake()->image('bukti.jpg')])
            ->assertSessionHasErrors('foto');

        $this->sebagaiAdmin()
            ->post(route('admin.pesanan.foto-bukti', 1), ['foto' => UploadedFile::fake()->create('bukan-gambar.pdf', 10, 'application/pdf')])
            ->assertSessionHasErrors('foto');

        $this->assertNull(Pesanan::findOrFail(1)->foto_bukti_sampai);
        $this->assertSame([], Storage::disk('public')->allFiles('bukti-sampai'));
    }
}
