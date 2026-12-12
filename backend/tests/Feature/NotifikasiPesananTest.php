<?php

namespace Tests\Feature;

use App\Models\PerangkatPelanggan;
use App\Models\Pesanan;
use App\Services\ServisNotifikasi;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class NotifikasiPesananTest extends TestCase
{
    use RefreshDatabase;

    private string $berkasKredensial;

    protected function setUp(): void
    {
        parent::setUp();

        $this->seed();
        Http::preventStrayRequests();
    }

    protected function tearDown(): void
    {
        if (isset($this->berkasKredensial) && is_file($this->berkasKredensial)) {
            unlink($this->berkasKredensial);
        }

        parent::tearDown();
    }

    private function sebagaiPembeli(): static
    {
        return $this->withHeader('Authorization', 'Bearer '.config('zenvora.token_pembeli'));
    }

    private function sebagaiAdmin(): static
    {
        return $this->withSession(['admin_terautentikasi' => true]);
    }

    /**
     * Kredensial palsu; token akses diletakkan di cache agar tes tidak perlu
     * menandatangani JWT sungguhan.
     */
    private function aktifkanFcm(string $kunciPrivat = 'kunci-palsu'): void
    {
        $this->berkasKredensial = tempnam(sys_get_temp_dir(), 'fcm');
        file_put_contents($this->berkasKredensial, json_encode([
            'project_id' => 'zenvora-uji',
            'client_email' => 'notifikasi@zenvora-uji.iam.gserviceaccount.com',
            'private_key' => $kunciPrivat,
            'token_uri' => 'https://oauth2.googleapis.com/token',
        ]));
        config(['services.fcm.kredensial' => $this->berkasKredensial]);
        Cache::put(ServisNotifikasi::KUNCI_CACHE_TOKEN, 'token-akses-uji', 60);
    }

    private function daftarkanPerangkatPembeli(string $token = 'token-fcm-hp-1'): void
    {
        $this->sebagaiPembeli()
            ->postJson('/api/perangkat', ['token' => $token, 'platform' => 'android'])
            ->assertOk();
    }

    private function pesananMenungguKonfirmasi(): Pesanan
    {
        $pesanan = Pesanan::findOrFail(1);
        $pesanan->update(['status' => 'menunggu_konfirmasi']);

        return $pesanan;
    }

    public function test_perangkat_terdaftar_sekali_walau_dikirim_berulang(): void
    {
        $this->daftarkanPerangkatPembeli();
        $this->daftarkanPerangkatPembeli();

        $this->assertSame(1, PerangkatPelanggan::where('token', 'token-fcm-hp-1')->count());
    }

    public function test_token_perangkat_wajib_diisi(): void
    {
        $this->sebagaiPembeli()
            ->postJson('/api/perangkat', ['platform' => 'android'])
            ->assertUnprocessable()
            ->assertJsonStructure(['errors' => ['token']]);
    }

    public function test_pendaftaran_perangkat_butuh_token_pembeli(): void
    {
        $this->postJson('/api/perangkat', ['token' => 'x'])->assertUnauthorized();
    }

    public function test_tanpa_kredensial_tidak_ada_notifikasi_dikirim(): void
    {
        Http::fake();
        $this->daftarkanPerangkatPembeli();
        $pesanan = $this->pesananMenungguKonfirmasi();

        $this->sebagaiAdmin()
            ->post(route('admin.pesanan.status', $pesanan), ['status' => 'dibayar'])
            ->assertRedirect();

        Http::assertNothingSent();
        $this->assertSame('dibayar', $pesanan->fresh()->status);
    }

    public function test_konfirmasi_pembayaran_mengirim_notifikasi_ke_perangkat_pembeli(): void
    {
        $this->aktifkanFcm();
        Http::fake(['fcm.googleapis.com/*' => Http::response(['name' => 'projects/zenvora-uji/messages/1'])]);
        $this->daftarkanPerangkatPembeli();
        $pesanan = $this->pesananMenungguKonfirmasi();

        $this->sebagaiAdmin()
            ->post(route('admin.pesanan.status', $pesanan), ['status' => 'dibayar'])
            ->assertRedirect();

        Http::assertSent(function (Request $permintaan) use ($pesanan) {
            return $permintaan->url() === 'https://fcm.googleapis.com/v1/projects/zenvora-uji/messages:send'
                && $permintaan->hasHeader('Authorization', 'Bearer token-akses-uji')
                && $permintaan['message']['token'] === 'token-fcm-hp-1'
                && $permintaan['message']['notification']['title'] === 'Pembayaran diterima'
                && $permintaan['message']['data']['pesanan_id'] === (string) $pesanan->id
                && $permintaan['message']['android']['notification']['channel_id'] === 'pesanan';
        });
    }

    public function test_input_resi_mengabarkan_nomor_resi(): void
    {
        $this->aktifkanFcm();
        Http::fake(['fcm.googleapis.com/*' => Http::response([])]);
        $this->daftarkanPerangkatPembeli();
        $pesanan = Pesanan::findOrFail(1);
        $pesanan->update(['status' => 'diproses']);

        $this->sebagaiAdmin()
            ->post(route('admin.pesanan.resi', $pesanan), ['nomor_resi' => 'JNE123456'])
            ->assertRedirect();

        Http::assertSent(fn (Request $p) => str_contains($p['message']['notification']['body'], 'JNE123456')
            && $p['message']['data']['status'] === 'dikirim');
    }

    public function test_penolakan_bukti_dikabarkan_beserta_alasannya(): void
    {
        $this->aktifkanFcm();
        Http::fake(['fcm.googleapis.com/*' => Http::response([])]);
        $this->daftarkanPerangkatPembeli();
        $pesanan = $this->pesananMenungguKonfirmasi();
        $pesanan->update(['bukti_bayar_path' => 'bukti-bayar/contoh.jpg']);

        $this->sebagaiAdmin()
            ->post(route('admin.pesanan.tolak-bukti', $pesanan), ['catatan' => 'Nominal kurang'])
            ->assertRedirect();

        Http::assertSent(fn (Request $p) => $p['message']['notification']['title'] === 'Bukti transfer ditolak'
            && str_contains($p['message']['notification']['body'], 'Nominal kurang'));
    }

    public function test_token_yang_tidak_terdaftar_lagi_dihapus(): void
    {
        $this->aktifkanFcm();
        Http::fake(['fcm.googleapis.com/*' => Http::response([
            'error' => [
                'code' => 404,
                'status' => 'NOT_FOUND',
                'details' => [['errorCode' => 'UNREGISTERED']],
            ],
        ], 404)]);
        $this->daftarkanPerangkatPembeli();
        $pesanan = $this->pesananMenungguKonfirmasi();

        $this->sebagaiAdmin()
            ->post(route('admin.pesanan.status', $pesanan), ['status' => 'dibayar'])
            ->assertRedirect();

        $this->assertDatabaseMissing('perangkat_pelanggan', ['token' => 'token-fcm-hp-1']);
    }

    public function test_gangguan_fcm_tidak_menggagalkan_perubahan_status(): void
    {
        $this->aktifkanFcm();
        Http::fake(['fcm.googleapis.com/*' => Http::response(['error' => ['status' => 'INTERNAL']], 500)]);
        $this->daftarkanPerangkatPembeli();
        $pesanan = $this->pesananMenungguKonfirmasi();

        $this->sebagaiAdmin()
            ->post(route('admin.pesanan.status', $pesanan), ['status' => 'dibayar'])
            ->assertRedirect()
            ->assertSessionHas('status');

        $this->assertSame('dibayar', $pesanan->fresh()->status);
        $this->assertDatabaseHas('perangkat_pelanggan', ['token' => 'token-fcm-hp-1']);
    }

    public function test_status_tanpa_kabar_tidak_mengirim_apa_pun(): void
    {
        $servis = app(ServisNotifikasi::class);
        $pesanan = Pesanan::findOrFail(1);
        $pesanan->status = 'menunggu_konfirmasi';

        $this->assertNull($servis->isiUntuk($pesanan));
    }

    public function test_jwt_akun_layanan_ditandatangani_rs256_dan_ditukar_token_akses(): void
    {
        $kunci = @openssl_pkey_new(['private_key_bits' => 2048, 'private_key_type' => OPENSSL_KEYTYPE_RSA]);

        if ($kunci === false) {
            $this->markTestSkipped('OpenSSL di mesin ini tidak dapat membuat kunci RSA (openssl.cnf tidak ada).');
        }

        openssl_pkey_export($kunci, $pem);
        $publik = openssl_pkey_get_details($kunci)['key'];
        $this->aktifkanFcm($pem);
        Cache::forget(ServisNotifikasi::KUNCI_CACHE_TOKEN);
        Http::fake(['oauth2.googleapis.com/*' => Http::response(['access_token' => 'ya29.uji', 'expires_in' => 3600])]);

        $servis = app(ServisNotifikasi::class);
        $token = $servis->tokenAkses($servis->kredensial());

        $this->assertSame('ya29.uji', $token);
        Http::assertSent(function (Request $p) use ($publik) {
            [$kepala, $muatan, $tanda] = explode('.', $p['assertion']);
            $dekode = fn (string $s) => base64_decode(strtr($s, '-_', '+/'));
            $klaim = json_decode($dekode($muatan), true);

            return $p['grant_type'] === 'urn:ietf:params:oauth:grant-type:jwt-bearer'
                && json_decode($dekode($kepala), true)['alg'] === 'RS256'
                && $klaim['scope'] === 'https://www.googleapis.com/auth/firebase.messaging'
                && openssl_verify("{$kepala}.{$muatan}", $dekode($tanda), $publik, OPENSSL_ALGO_SHA256) === 1;
        });
    }
}
