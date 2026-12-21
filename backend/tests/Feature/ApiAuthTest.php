<?php

namespace Tests\Feature;

use App\Models\Pelanggan;
use Illuminate\Foundation\Testing\RefreshDatabase;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class ApiAuthTest extends TestCase
{
    use RefreshDatabase;

    /**
     * @return array<string, string>
     */
    private function dataDaftar(array $timpa = []): array
    {
        return array_merge([
            'nama' => 'Budi Santoso',
            'email' => 'budi@zenvora.test',
            'password' => 'rahasia123',
            'password_confirmation' => 'rahasia123',
            'no_hp' => '081200000001',
        ], $timpa);
    }

    public function test_pembeli_dapat_mendaftar_dan_langsung_menerima_token(): void
    {
        $this->postJson('/api/auth/daftar', $this->dataDaftar())
            ->assertCreated()
            ->assertJsonPath('status', 'sukses')
            ->assertJsonPath('data.tipe', 'bearer')
            ->assertJsonPath('data.pelanggan.email', 'budi@zenvora.test')
            ->assertJsonMissingPath('data.pelanggan.password')
            ->assertJsonStructure(['data' => ['token', 'kedaluwarsa_detik']]);

        $pelanggan = Pelanggan::where('email', 'budi@zenvora.test')->firstOrFail();
        $this->assertNotSame('rahasia123', $pelanggan->password);
    }

    public function test_email_dinormalisasi_menjadi_huruf_kecil(): void
    {
        $this->postJson('/api/auth/daftar', $this->dataDaftar(['email' => '  Budi@Zenvora.TEST ']))
            ->assertCreated();

        $this->assertDatabaseHas('pelanggan', ['email' => 'budi@zenvora.test']);
    }

    public function test_daftar_dengan_email_ganda_ditolak_422(): void
    {
        Pelanggan::factory()->create(['email' => 'budi@zenvora.test']);

        $this->postJson('/api/auth/daftar', $this->dataDaftar())
            ->assertStatus(422)
            ->assertJsonPath('errors.email.0', 'Email sudah terdaftar');
    }

    public function test_daftar_dengan_kata_sandi_pendek_atau_tidak_cocok_ditolak_422(): void
    {
        $this->postJson('/api/auth/daftar', $this->dataDaftar(['password' => 'pendek', 'password_confirmation' => 'pendek']))
            ->assertStatus(422)
            ->assertJsonPath('errors.password.0', 'Kata sandi minimal 8 karakter');

        $this->postJson('/api/auth/daftar', $this->dataDaftar(['password_confirmation' => 'berbeda123']))
            ->assertStatus(422)
            ->assertJsonPath('errors.password.0', 'Konfirmasi kata sandi tidak sama');
    }

    public function test_pembeli_dapat_masuk_dengan_kredensial_benar(): void
    {
        Pelanggan::factory()->create(['email' => 'budi@zenvora.test', 'password' => 'rahasia123']);

        $this->postJson('/api/auth/masuk', ['email' => 'BUDI@zenvora.test', 'password' => 'rahasia123'])
            ->assertOk()
            ->assertJsonPath('data.pelanggan.email', 'budi@zenvora.test')
            ->assertJsonStructure(['data' => ['token', 'tipe', 'kedaluwarsa_detik']]);
    }

    public function test_masuk_dengan_kata_sandi_salah_atau_email_tak_dikenal_ditolak_401(): void
    {
        Pelanggan::factory()->create(['email' => 'budi@zenvora.test', 'password' => 'rahasia123']);

        $this->postJson('/api/auth/masuk', ['email' => 'budi@zenvora.test', 'password' => 'salah-total'])
            ->assertUnauthorized()
            ->assertJsonPath('message', 'Email atau kata sandi salah');

        $this->postJson('/api/auth/masuk', ['email' => 'hantu@zenvora.test', 'password' => 'rahasia123'])
            ->assertUnauthorized()
            ->assertJsonPath('message', 'Email atau kata sandi salah');
    }

    public function test_masuk_tanpa_isian_ditolak_422(): void
    {
        $this->postJson('/api/auth/masuk', [])
            ->assertStatus(422)
            ->assertJsonStructure(['errors' => ['email', 'password']]);
    }

    public function test_token_memuat_klaim_peran_dan_dapat_dipakai_untuk_profil(): void
    {
        $token = $this->postJson('/api/auth/daftar', $this->dataDaftar())->json('data.token');

        $klaim = json_decode(base64_decode(strtr(explode('.', $token)[1], '-_', '+/')), true);
        $this->assertSame('pembeli', $klaim['peran']);
        $this->assertArrayHasKey('exp', $klaim);

        $this->withToken($token)->getJson('/api/auth/saya')
            ->assertOk()
            ->assertJsonPath('data.email', 'budi@zenvora.test');
    }

    public function test_pembeli_dapat_mengubah_nama_dan_nomor_hp(): void
    {
        $token = $this->postJson('/api/auth/daftar', $this->dataDaftar())->json('data.token');

        $this->withToken($token)->patchJson('/api/auth/saya', [
            'nama' => '  Budi Baru  ',
            'no_hp' => '089900000002',
        ])
            ->assertOk()
            ->assertJsonPath('message', 'Profil berhasil diperbarui')
            ->assertJsonPath('data.nama', 'Budi Baru')
            ->assertJsonPath('data.no_hp', '089900000002')
            ->assertJsonPath('data.email', 'budi@zenvora.test');

        $this->withToken($token)->getJson('/api/auth/saya')
            ->assertJsonPath('data.nama', 'Budi Baru');
    }

    public function test_ubah_profil_tidak_mengubah_email_atau_kata_sandi(): void
    {
        $token = $this->postJson('/api/auth/daftar', $this->dataDaftar())->json('data.token');

        $this->withToken($token)->patchJson('/api/auth/saya', [
            'nama' => 'Budi Baru',
            'email' => 'penyusup@zenvora.test',
            'password' => 'sandibaru123',
        ])->assertOk()->assertJsonPath('data.email', 'budi@zenvora.test');

        $this->postJson('/api/auth/masuk', ['email' => 'budi@zenvora.test', 'password' => 'rahasia123'])
            ->assertOk();
    }

    public function test_ubah_profil_tanpa_nama_atau_tanpa_token_ditolak(): void
    {
        $token = $this->postJson('/api/auth/daftar', $this->dataDaftar())->json('data.token');

        $this->withToken($token)->patchJson('/api/auth/saya', ['nama' => '   '])
            ->assertStatus(422)
            ->assertJsonPath('errors.nama.0', 'Nama wajib diisi');

        $this->withToken($token)->patchJson('/api/auth/saya', ['nama' => str_repeat('a', 101)])
            ->assertStatus(422);

        $this->flushHeaders();
        $this->app['auth']->forgetGuards();

        $this->patchJson('/api/auth/saya', ['nama' => 'Budi Baru'])->assertUnauthorized();
    }

    public function test_profil_tanpa_token_atau_dengan_token_rusak_ditolak_401(): void
    {
        $this->getJson('/api/auth/saya')
            ->assertUnauthorized()
            ->assertJsonPath('status', 'gagal');

        $token = $this->postJson('/api/auth/daftar', $this->dataDaftar())->json('data.token');

        [$header, , $tandaTangan] = explode('.', $token);
        $payloadPalsu = rtrim(strtr(base64_encode((string) json_encode(['sub' => 1, 'peran' => 'admin', 'exp' => time() + 3600])), '+/', '-_'), '=');

        $this->withToken("{$header}.{$payloadPalsu}.{$tandaTangan}")->getJson('/api/auth/saya')
            ->assertUnauthorized();
    }

    public function test_keluar_mencabut_token(): void
    {
        $token = $this->postJson('/api/auth/daftar', $this->dataDaftar())->json('data.token');

        $this->withToken($token)->postJson('/api/auth/keluar')->assertOk();

        $this->withToken($token)->getJson('/api/auth/saya')->assertUnauthorized();
    }

    public function test_segarkan_menerbitkan_token_baru_dan_mencabut_yang_lama(): void
    {
        $lama = $this->postJson('/api/auth/daftar', $this->dataDaftar())->json('data.token');

        $baru = $this->withToken($lama)->postJson('/api/auth/segarkan')
            ->assertOk()
            ->json('data.token');

        $this->assertNotSame($lama, $baru);

        $this->withToken($lama)->getJson('/api/auth/saya')->assertUnauthorized();

        $this->withToken($baru)->getJson('/api/auth/saya')->assertOk();
    }

    /**
     * @return list<array{0: string, 1: string}>
     */
    public static function rutePelanggan(): array
    {
        return [
            ['GET', '/api/keranjang'],
            ['GET', '/api/pesanan'],
            ['GET', '/api/pesanan/1'],
            ['POST', '/api/checkout'],
            ['GET', '/api/kurir'],
            ['POST', '/api/perangkat'],
            ['GET', '/api/metode-pembayaran'],
            ['GET', '/api/produk'],
        ];
    }

    #[DataProvider('rutePelanggan')]
    public function test_rute_pelanggan_tanpa_token_ditolak_401(string $metode, string $jalur): void
    {
        $this->json($metode, $jalur)
            ->assertUnauthorized()
            ->assertJsonPath('status', 'gagal');
    }

    #[DataProvider('rutePelanggan')]
    public function test_rute_pelanggan_dengan_token_rusak_ditolak_401(string $metode, string $jalur): void
    {
        $this->withToken('bukan.token.jwt')
            ->json($metode, $jalur)
            ->assertUnauthorized();
    }

    public function test_token_statis_lama_tidak_lagi_berlaku(): void
    {
        $this->withToken('zenvora-dev-token-2026')
            ->getJson('/api/pesanan')
            ->assertUnauthorized();
    }

    public function test_token_pembeli_baru_hanya_melihat_pesanannya_sendiri(): void
    {
        $token = $this->postJson('/api/auth/daftar', $this->dataDaftar())->json('data.token');

        $this->withToken($token)
            ->getJson('/api/pesanan')
            ->assertOk()
            ->assertJsonCount(0, 'data');
    }
}
