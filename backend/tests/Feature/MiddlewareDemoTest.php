<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class MiddlewareDemoTest extends TestCase
{
    use RefreshDatabase;

    public function test_header_galat_demo_berlaku_di_environment_testing(): void
    {
        $this->withHeader('X-Demo-Error', 'true')
            ->postJson('/api/auth/masuk', [])
            ->assertStatus(500);
    }

    public function test_header_galat_demo_diabaikan_di_produksi(): void
    {
        $this->app['env'] = 'production';

        $this->withHeader('X-Demo-Error', 'true')
            ->postJson('/api/auth/masuk', [])
            ->assertStatus(422);
    }

    public function test_flag_galat_dari_konfigurasi_diabaikan_di_produksi(): void
    {
        $this->app['env'] = 'production';
        config(['zenvora.paksa_galat' => true]);

        $this->postJson('/api/auth/masuk', [])->assertStatus(422);
    }
}
