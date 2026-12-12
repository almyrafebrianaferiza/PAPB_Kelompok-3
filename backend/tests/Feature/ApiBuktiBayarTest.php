<?php

namespace Tests\Feature;

use App\Models\Keranjang;
use App\Models\Pesanan;
use App\Services\ServisBuktiBayar;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Testing\TestResponse;
use Tests\TestCase;

class ApiBuktiBayarTest extends TestCase
{
    use RefreshDatabase;

    private const METODE_TUNAI = 1;

    private const METODE_TRANSFER = 2;

    protected function setUp(): void
    {
        parent::setUp();

        $this->seed();
        Storage::fake(ServisBuktiBayar::DISK);
        $this->withHeader('Authorization', 'Bearer '.config('zenvora.token_pembeli'));
    }

    private function buatPesanan(int $metodeId = self::METODE_TRANSFER): int
    {
        Keranjang::query()->delete();
        $this->postJson('/api/keranjang', ['produk_id' => 1, 'jumlah' => 1])->assertSuccessful();

        return $this->postJson('/api/checkout', [
            'kurir_id' => 1,
            'metode_pembayaran_id' => $metodeId,
            'nama_penerima' => 'Ahmad Fauzi',
            'alamat_penerima' => 'Jl. Ijen No. 45, Klojen, Kota Malang',
        ], ['X-Kunci-Idempoten' => 'kunci-'.uniqid()])->assertCreated()->json('data.id');
    }

    /**
     * @param  array<string, string>  $header
     */
    private function unggah(int $id, ?UploadedFile $berkas = null, array $header = []): TestResponse
    {
        return $this->post(
            "/api/pesanan/{$id}/bukti-bayar",
            ['bukti' => $berkas ?? UploadedFile::fake()->image('bukti.jpg', 3000, 2000)],
            ['Accept' => 'application/json', ...$header]
        );
    }

    public function test_rincian_transfer_memuat_rekening_tujuan(): void
    {
        $id = $this->buatPesanan();

        $this->getJson("/api/pesanan/{$id}")
            ->assertOk()
            ->assertJsonPath('data.rekening_tujuan.bank', config('zenvora.rekening.bank'))
            ->assertJsonPath('data.ada_bukti_bayar', false);
    }

    public function test_rincian_tunai_tanpa_rekening_tujuan(): void
    {
        $id = $this->buatPesanan(self::METODE_TUNAI);

        $this->getJson("/api/pesanan/{$id}")->assertOk()->assertJsonPath('data.rekening_tujuan', null);
    }

    public function test_unggah_bukti_memperkecil_gambar_dan_menunggu_konfirmasi(): void
    {
        $id = $this->buatPesanan();

        $this->unggah($id)
            ->assertOk()
            ->assertJsonPath('data.status', 'menunggu_konfirmasi')
            ->assertJsonPath('data.ada_bukti_bayar', true);

        $jalur = Pesanan::find($id)->bukti_bayar_path;
        Storage::disk(ServisBuktiBayar::DISK)->assertExists($jalur);

        [$lebar, $tinggi, $tipe] = getimagesizefromstring(Storage::disk(ServisBuktiBayar::DISK)->get($jalur));
        $this->assertSame(1280, max($lebar, $tinggi));
        $this->assertSame(IMAGETYPE_JPEG, $tipe);
    }

    public function test_unggah_ulang_berkunci_aman_dan_tidak_menyimpan_file_kedua(): void
    {
        $id = $this->buatPesanan();

        foreach (range(1, 2) as $percobaan) {
            $this->unggah($id, null, ['X-Kunci-Idempoten' => 'kunci-bukti-0001'])
                ->assertOk()
                ->assertJsonPath('data.status', 'menunggu_konfirmasi');
        }

        $this->assertCount(1, Storage::disk(ServisBuktiBayar::DISK)->allFiles('bukti-bayar'));
    }

    public function test_unggah_ulang_tanpa_kunci_bentrok(): void
    {
        $id = $this->buatPesanan();

        $this->unggah($id)->assertOk();
        $this->unggah($id)->assertConflict();
        $this->assertCount(1, Storage::disk(ServisBuktiBayar::DISK)->allFiles('bukti-bayar'));
    }

    public function test_bukti_ditolak_untuk_pesanan_tunai(): void
    {
        $id = $this->buatPesanan(self::METODE_TUNAI);

        $this->unggah($id)->assertUnprocessable();
        $this->assertEmpty(Storage::disk(ServisBuktiBayar::DISK)->allFiles('bukti-bayar'));
    }

    public function test_berkas_bukan_gambar_ditolak(): void
    {
        $id = $this->buatPesanan();

        $this->unggah($id, UploadedFile::fake()->create('bukti.pdf', 100, 'application/pdf'))
            ->assertUnprocessable()
            ->assertJsonStructure(['errors' => ['bukti']]);
    }

    public function test_gambar_lebih_dari_dua_mb_ditolak(): void
    {
        $id = $this->buatPesanan();

        $this->unggah($id, UploadedFile::fake()->image('bukti.jpg')->size(3000))->assertUnprocessable();
    }

    public function test_pesanan_yang_tidak_ada_404(): void
    {
        $this->unggah(999999)->assertNotFound();
    }

    public function test_konfirmasi_tanpa_bukti_ditolak_untuk_transfer(): void
    {
        $id = $this->buatPesanan();

        $this->patchJson("/api/pesanan/{$id}/status", ['status' => 'menunggu_konfirmasi'])
            ->assertUnprocessable()
            ->assertJsonStructure(['errors' => ['bukti']]);
    }

    public function test_pembeli_dapat_melihat_bukti_miliknya(): void
    {
        $id = $this->buatPesanan();
        $this->get("/api/pesanan/{$id}/bukti-bayar")->assertNotFound();

        $this->unggah($id)->assertOk();

        $this->get("/api/pesanan/{$id}/bukti-bayar")
            ->assertOk()
            ->assertHeader('Content-Type', 'image/jpeg');
    }

    public function test_bukti_tidak_dapat_dibuka_tanpa_token(): void
    {
        $id = $this->buatPesanan();
        $this->unggah($id)->assertOk();

        $this->withHeader('Authorization', '')
            ->getJson("/api/pesanan/{$id}/bukti-bayar")
            ->assertUnauthorized();
    }

    public function test_admin_melihat_dan_menolak_bukti(): void
    {
        $id = $this->buatPesanan();
        $this->unggah($id)->assertOk();
        $jalur = Pesanan::find($id)->bukti_bayar_path;
        $admin = $this->withSession(['admin_terautentikasi' => true]);

        $admin->get(route('admin.pesanan.show', $id))
            ->assertOk()
            ->assertSee('Bukti Transfer')
            ->assertSee('Tolak Bukti');
        $admin->get(route('admin.pesanan.bukti', $id))->assertOk();

        $admin->post(route('admin.pesanan.tolak-bukti', $id), ['catatan' => 'Nominal tidak sesuai'])
            ->assertRedirect();

        Storage::disk(ServisBuktiBayar::DISK)->assertMissing($jalur);
        $this->getJson("/api/pesanan/{$id}")
            ->assertJsonPath('data.status', 'menunggu_pembayaran')
            ->assertJsonPath('data.ada_bukti_bayar', false)
            ->assertJsonPath('data.catatan_penolakan_bukti', 'Nominal tidak sesuai');

        // Setelah ditolak, pembeli dapat mengunggah ulang.
        $this->unggah($id)->assertOk()->assertJsonPath('data.catatan_penolakan_bukti', null);
    }

    public function test_admin_wajib_mengisi_alasan_penolakan(): void
    {
        $id = $this->buatPesanan();
        $this->unggah($id)->assertOk();

        $this->withSession(['admin_terautentikasi' => true])
            ->post(route('admin.pesanan.tolak-bukti', $id), ['catatan' => ''])
            ->assertSessionHasErrors('catatan');
    }

    public function test_tamu_tidak_dapat_melihat_bukti_di_panel(): void
    {
        $id = $this->buatPesanan();
        $this->unggah($id)->assertOk();

        $this->get(route('admin.pesanan.bukti', $id))->assertRedirect(route('admin.masuk'));
    }
}
