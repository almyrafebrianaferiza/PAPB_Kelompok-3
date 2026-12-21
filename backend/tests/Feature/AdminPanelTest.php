<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Log;
use Mockery;
use Tests\TestCase;

class AdminPanelTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        config([
            'admin.email' => 'admin@zenvora.test',
            'admin.password' => 'rahasia123',
        ]);
    }

    public function test_tamu_diarahkan_ke_halaman_masuk(): void
    {
        $this->get('/admin')->assertRedirect(route('admin.masuk'));
    }

    public function test_halaman_utama_mengarahkan_tamu_ke_halaman_masuk(): void
    {
        $this->get('/')->assertRedirect(route('admin.dashboard'));

        $this->followingRedirects()->get('/')->assertOk()->assertSee('Masuk Panel Penjual');
    }

    public function test_halaman_utama_mengarahkan_admin_ke_dashboard(): void
    {
        $this->withSession(['admin_terautentikasi' => true])
            ->followingRedirects()
            ->get('/')
            ->assertOk()
            ->assertDontSee('Masuk Panel Penjual');
    }

    public function test_halaman_masuk_dapat_dibuka(): void
    {
        $this->get('/admin/masuk')
            ->assertOk()
            ->assertSee('Masuk Panel Penjual')
            ->assertSee('data-toggle-password="password"', false)
            ->assertSee('Tampilkan kata sandi');
    }

    public function test_admin_dapat_masuk_dan_melihat_dashboard(): void
    {
        $response = $this->post('/admin/masuk', [
            'email' => 'admin@zenvora.test',
            'password' => 'rahasia123',
        ]);

        $response->assertRedirect(route('admin.dashboard'));
        $this->assertTrue(session('admin_terautentikasi'));

        $this->get('/admin')
            ->assertOk()
            ->assertSee('Dashboard')
            ->assertSee('Omzet Selesai');
    }

    public function test_kredensial_salah_ditolak(): void
    {
        $response = $this->from('/admin/masuk')->post('/admin/masuk', [
            'email' => 'admin@zenvora.test',
            'password' => 'salah-total',
        ]);

        $response->assertRedirect('/admin/masuk');
        $response->assertSessionHasErrors('email');
        $this->assertFalse(session('admin_terautentikasi', false));
    }

    public function test_percobaan_masuk_gagal_dicatat_tanpa_kata_sandi(): void
    {
        Log::spy();

        $this->post('/admin/masuk', [
            'email' => 'penyusup@contoh.test',
            'password' => 'tebakan-rahasia',
        ]);

        Log::shouldHaveReceived('warning')->once()->with(
            'Percobaan masuk admin gagal',
            Mockery::on(fn (array $konteks): bool => $konteks['email'] === 'penyusup@contoh.test'
                && $konteks['percobaan'] === 1
                && ! in_array('tebakan-rahasia', $konteks, true)),
        );
    }

    public function test_halaman_masuk_membawa_header_keamanan(): void
    {
        $this->get('/admin/masuk')
            ->assertHeader('X-Frame-Options', 'DENY')
            ->assertHeader('X-Content-Type-Options', 'nosniff')
            ->assertHeader('Referrer-Policy', 'strict-origin-when-cross-origin')
            ->assertHeaderMissing('Strict-Transport-Security');

        $this->get('https://localhost/admin/masuk')
            ->assertHeader('Strict-Transport-Security', 'max-age=31536000');
    }

    public function test_admin_dapat_keluar(): void
    {
        $response = $this->withSession(['admin_terautentikasi' => true])
            ->post('/admin/keluar');

        $response->assertRedirect(route('admin.masuk'));

        $this->get('/admin')->assertRedirect(route('admin.masuk'));
    }

    public function test_admin_keluar_otomatis_saat_tab_ditutup(): void
    {
        $response = $this->withSession(['admin_terautentikasi' => true])
            ->post('/admin/keluar', ['alasan' => 'tab-ditutup']);

        $response->assertRedirect(route('admin.masuk'))
            ->assertSessionHas('status', 'Sesi berakhir karena tab panel admin ditutup. Silakan masuk kembali.');

        $this->get('/admin')->assertRedirect(route('admin.masuk'));
    }

    public function test_dashboard_memuat_penjaga_tab(): void
    {
        $this->withSession(['admin_terautentikasi' => true])
            ->get('/admin')
            ->assertOk()
            ->assertSee('zenvora-admin-tab', false)
            ->assertSee('id="form-keluar-tab"', false);
    }

    public function test_cookie_sesi_berakhir_saat_browser_ditutup(): void
    {
        $this->assertTrue((bool) config('session.expire_on_close'));
    }
}
