<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class TandaiServer
{
    /**
     * Menandai setiap respons dengan server aplikasi yang melayaninya,
     * agar pembagian beban di belakang proxy dapat diperlihatkan.
     */
    public function handle(Request $request, Closure $next): Response
    {
        $respons = $next($request);
        $respons->headers->set('X-Served-By', (string) config('app.nama_server'));

        return $respons;
    }
}
