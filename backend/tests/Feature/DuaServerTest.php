<?php

namespace Tests\Feature;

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

    public function test_setiap_respons_membawa_penanda_server(): void
    {
        config(['app.nama_server' => 'server-2']);

        $this->getJson('/api/produk')->assertUnauthorized()->assertHeader('X-Served-By', 'server-2');
        $this->get('/admin/masuk')->assertHeader('X-Served-By', 'server-2');
        $this->getJson('/api/tidak-ada')->assertNotFound()->assertHeader('X-Served-By', 'server-2');
    }
}
