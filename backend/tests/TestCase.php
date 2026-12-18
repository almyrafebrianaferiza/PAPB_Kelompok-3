<?php

namespace Tests;

use App\Models\Pelanggan;
use Illuminate\Foundation\Testing\TestCase as BaseTestCase;

abstract class TestCase extends BaseTestCase
{
    /**
     * Pembeli seeder (id 1) atau pelanggan yang diberikan, sebagai header Bearer JWT.
     *
     * @return array<string, string>
     */
    protected function headerPembeli(?Pelanggan $pelanggan = null): array
    {
        $pelanggan ??= Pelanggan::findOrFail(1);

        return ['Authorization' => 'Bearer '.auth('api')->login($pelanggan)];
    }

    /**
     * Di produksi tiap request berjalan di proses sendiri. Dalam satu proses
     * tes, singleton JWT menyimpan token dan pengguna request sebelumnya,
     * sehingga dibuang sebelum setiap request.
     */
    protected function mulaiRequestBaru(): void
    {
        foreach (['tymon.jwt', 'tymon.jwt.auth', 'tymon.jwt.parser', 'tymon.jwt.manager', 'tymon.jwt.payload.factory'] as $layanan) {
            $this->app->forgetInstance($layanan);
        }

        $this->app['auth']->forgetGuards();
    }

    /**
     * @param  array<string, mixed>  $parameters
     * @param  array<string, mixed>  $cookies
     * @param  array<string, mixed>  $files
     * @param  array<string, mixed>  $server
     */
    public function call($method, $uri, $parameters = [], $cookies = [], $files = [], $server = [], $content = null)
    {
        $this->mulaiRequestBaru();

        return parent::call($method, $uri, $parameters, $cookies, $files, $server, $content);
    }
}
