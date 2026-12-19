<?php

namespace Tests\Feature;

use Illuminate\Support\Facades\Route;
use Tests\TestCase;

class SwaggerTest extends TestCase
{
    public function test_halaman_swagger_dapat_dibuka_tanpa_token(): void
    {
        $this->get('/api/documentation')->assertOk()->assertSee('/openapi.json');
    }

    public function test_spesifikasi_mencakup_persis_semua_rute_api(): void
    {
        $spesifikasi = json_decode((string) file_get_contents(public_path('openapi.json')), true, flags: JSON_THROW_ON_ERROR);

        $terdokumentasi = collect($spesifikasi['paths'])->flatMap(fn (array $jalur, string $uri) => collect($jalur)
            ->keys()
            ->intersect(['get', 'post', 'put', 'patch', 'delete'])
            ->map(fn (string $metode) => strtoupper($metode).' '.ltrim($uri, '/')))
            ->sort()->values()->all();

        $rute = collect(Route::getRoutes())
            ->filter(fn ($rute) => str_starts_with($rute->uri(), 'api/') && $rute->uri() !== 'api/documentation')
            ->map(fn ($rute) => $rute->methods()[0].' '.$rute->uri())
            ->sort()->values()->all();

        $this->assertSame($rute, $terdokumentasi);
    }
}
