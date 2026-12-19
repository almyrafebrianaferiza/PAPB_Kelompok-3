<?php

namespace Tests\Feature;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use Tests\TestCase;

class DuaServerTest extends TestCase
{
    public function test_endpoint_kesehatan_publik_melaporkan_server_dan_database(): void
    {
        config(['app.nama_server' => 'server-3']);

        $this->getJson('/api/kesehatan')
            ->assertOk()
            ->assertJsonPath('data.server', 'server-3')
            ->assertJsonPath('data.db_baca_ok', true)
            ->assertJsonPath('data.db_tulis_ok', true);
    }

    public function test_alamat_asli_dipercaya_hanya_dari_proxy_terdaftar(): void
    {
        Route::get('/uji-ip', fn (Request $request) => $request->ip());
        $header = ['X-Forwarded-For' => '203.0.113.9'];

        $this->get('/uji-ip', $header)->assertContent('127.0.0.1');

        config(['trustedproxy.proxies' => '127.0.0.1']);
        $this->get('/uji-ip', $header)->assertContent('203.0.113.9');
    }

    public function test_setiap_respons_membawa_penanda_server(): void
    {
        config(['app.nama_server' => 'server-2']);

        $this->getJson('/api/produk')->assertUnauthorized()->assertHeader('X-Served-By', 'server-2');
        $this->get('/admin/masuk')->assertHeader('X-Served-By', 'server-2');
        $this->getJson('/api/tidak-ada')->assertNotFound()->assertHeader('X-Served-By', 'server-2');
    }
}
