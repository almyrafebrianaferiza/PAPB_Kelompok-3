<?php

namespace Tests\Feature;

use App\Models\LogNotifikasiPembayaran;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminLogNotifikasiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        $this->catat('ZNV-SAH-1', sah: true, alasan: null);
        $this->catat('ZNV-PALSU-2', sah: false, alasan: 'signature_salah');
        $this->catat('ZNV-ULANG-3', sah: true, alasan: 'ganda');
    }

    private function catat(string $orderId, bool $sah, ?string $alasan): void
    {
        LogNotifikasiPembayaran::create([
            'order_id' => $orderId,
            'transaction_status' => 'settlement',
            'signature_valid' => $sah,
            'diproses' => $alasan === null,
            'alasan' => $alasan,
            'server' => 'S2',
            'payload' => [],
        ]);
    }

    private function sebagaiAdmin(): static
    {
        return $this->withSession(['admin_terautentikasi' => true]);
    }

    public function test_tamu_diarahkan_ke_halaman_masuk(): void
    {
        $this->get('/admin/log-notifikasi')->assertRedirect(route('admin.masuk'));
    }

    public function test_menampilkan_semua_notifikasi_beserta_server_penerima(): void
    {
        $this->sebagaiAdmin()->get('/admin/log-notifikasi')
            ->assertOk()
            ->assertSee(['ZNV-SAH-1', 'ZNV-PALSU-2', 'ZNV-ULANG-3', 'S2']);
    }

    public function test_filter_tidak_valid_hanya_signature_salah(): void
    {
        $this->sebagaiAdmin()->get('/admin/log-notifikasi?filter=tidak_valid')
            ->assertSee('ZNV-PALSU-2')
            ->assertDontSee(['ZNV-SAH-1', 'ZNV-ULANG-3']);
    }

    public function test_filter_ganda_dan_pencarian_order_id(): void
    {
        $this->sebagaiAdmin()->get('/admin/log-notifikasi?filter=ganda')
            ->assertSee('ZNV-ULANG-3')
            ->assertDontSee(['ZNV-SAH-1', 'ZNV-PALSU-2']);

        $this->sebagaiAdmin()->get('/admin/log-notifikasi?cari=PALSU')
            ->assertSee('ZNV-PALSU-2')
            ->assertDontSee('ZNV-SAH-1');
    }
}
