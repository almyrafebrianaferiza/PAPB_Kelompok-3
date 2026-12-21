<?php

namespace Tests\Feature;

use App\Models\Pelanggan;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Mockery;
use Tests\TestCase;

class AdminPelangganTest extends TestCase
{
    use RefreshDatabase;

    private function sebagaiAdmin(): static
    {
        return $this->withSession(['admin_terautentikasi' => true]);
    }

    public function test_tamu_tidak_dapat_membuka_daftar_pelanggan(): void
    {
        $this->get(route('admin.pelanggan.index'))->assertRedirect(route('admin.masuk'));

        $pelanggan = Pelanggan::factory()->create();
        $this->post(route('admin.pelanggan.reset-sandi', $pelanggan))->assertRedirect(route('admin.masuk'));
        $this->assertTrue(Hash::check('password', $pelanggan->fresh()->password));
    }

    public function test_daftar_pelanggan_bisa_dicari(): void
    {
        Pelanggan::factory()->create(['nama' => 'Budi Santoso', 'email' => 'budi@contoh.test']);
        Pelanggan::factory()->create(['nama' => 'Siti Aminah', 'email' => 'siti@contoh.test']);

        $this->sebagaiAdmin()
            ->get(route('admin.pelanggan.index', ['cari' => 'budi']))
            ->assertOk()
            ->assertSee('budi@contoh.test')
            ->assertDontSee('siti@contoh.test');
    }

    public function test_reset_memberi_sandi_sementara_sekali_dan_sandi_lama_tidak_berlaku(): void
    {
        Log::spy();
        $pelanggan = Pelanggan::factory()->create(['email' => 'lupa@contoh.test']);

        $this->sebagaiAdmin()
            ->from(route('admin.pelanggan.index'))
            ->post(route('admin.pelanggan.reset-sandi', $pelanggan))
            ->assertRedirect(route('admin.pelanggan.index'));

        $sandiSementara = session('sandi_sementara')['sandi'];
        $this->assertSame(12, strlen($sandiSementara));

        $this->postJson('/api/auth/masuk', ['email' => 'lupa@contoh.test', 'password' => 'password'])
            ->assertUnauthorized();
        $this->postJson('/api/auth/masuk', ['email' => 'lupa@contoh.test', 'password' => $sandiSementara])
            ->assertOk();

        Log::shouldHaveReceived('info')->with(
            'Kata sandi pelanggan direset admin',
            Mockery::on(fn (array $konteks): bool => ! in_array($sandiSementara, $konteks, true)),
        );
    }

    public function test_sandi_sementara_tampil_lalu_hilang_di_kunjungan_berikutnya(): void
    {
        $pelanggan = Pelanggan::factory()->create();

        $this->sebagaiAdmin()
            ->followingRedirects()
            ->from(route('admin.pelanggan.index'))
            ->post(route('admin.pelanggan.reset-sandi', $pelanggan))
            ->assertSee('Kata sandi sementara untuk');

        $this->sebagaiAdmin()
            ->get(route('admin.pelanggan.index'))
            ->assertDontSee('Kata sandi sementara untuk');
    }
}
