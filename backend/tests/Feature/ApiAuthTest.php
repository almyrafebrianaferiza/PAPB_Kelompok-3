<?php

namespace Tests\Feature;

use App\Models\Pelanggan;
use Illuminate\Foundation\Testing\RefreshDatabase;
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

    /**
     * Dalam satu proses tes, guard JWT menyimpan token request sebelumnya.
     * Di produksi tiap request punya proses sendiri, jadi ini hanya untuk tes.
     */
    private function mulaiRequestBaru(): void
    {
        foreach (['tymon.jwt', 'tymon.jwt.auth', 'tymon.jwt.parser', 'tymon.jwt.manager', 'tymon.jwt.payload.factory'] as $layanan) {
            $this->app->forgetInstance($layanan);
        }
        $this->app['auth']->forgetGuards();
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

    public function test_profil_tanpa_token_atau_dengan_token_rusak_ditolak_401(): void
    {
        $this->getJson('/api/auth/saya')
            ->assertUnauthorized()
            ->assertJsonPath('status', 'gagal');

        $token = $this->postJson('/api/auth/daftar', $this->dataDaftar())->json('data.token');

        [$header, , $tandaTangan] = explode('.', $token);
        $payloadPalsu = rtrim(strtr(base64_encode((string) json_encode(['sub' => 1, 'peran' => 'admin', 'exp' => time() + 3600])), '+/', '-_'), '=');

        $this->mulaiRequestBaru();
        $this->withToken("{$header}.{$payloadPalsu}.{$tandaTangan}")->getJson('/api/auth/saya')
            ->assertUnauthorized();
    }

    public function test_keluar_mencabut_token(): void
    {
        $token = $this->postJson('/api/auth/daftar', $this->dataDaftar())->json('data.token');

        $this->withToken($token)->postJson('/api/auth/keluar')->assertOk();

        $this->mulaiRequestBaru();
        $this->withToken($token)->getJson('/api/auth/saya')->assertUnauthorized();
    }

    public function test_segarkan_menerbitkan_token_baru_dan_mencabut_yang_lama(): void
    {
        $lama = $this->postJson('/api/auth/daftar', $this->dataDaftar())->json('data.token');

        $baru = $this->withToken($lama)->postJson('/api/auth/segarkan')
            ->assertOk()
            ->json('data.token');

        $this->assertNotSame($lama, $baru);

        $this->mulaiRequestBaru();
        $this->withToken($lama)->getJson('/api/auth/saya')->assertUnauthorized();

        $this->mulaiRequestBaru();
        $this->withToken($baru)->getJson('/api/auth/saya')->assertOk();
    }
}
