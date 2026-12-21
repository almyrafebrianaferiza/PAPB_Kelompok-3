<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class HeaderKeamanan
{
    /**
     * Header keamanan dasar untuk semua respons: halaman tidak boleh dibingkai
     * situs lain (clickjacking), browser tidak menebak tipe konten, dan alamat
     * lengkap halaman admin tidak bocor lewat Referer.
     */
    public function handle(Request $request, Closure $next): Response
    {
        $respons = $next($request);

        $respons->headers->set('X-Frame-Options', 'DENY');
        $respons->headers->set('X-Content-Type-Options', 'nosniff');
        $respons->headers->set('Referrer-Policy', 'strict-origin-when-cross-origin');
        $respons->headers->set('Permissions-Policy', 'camera=(), microphone=(), geolocation=()');

        // Hanya bila permintaan memang lewat HTTPS (proxy tepercaya meneruskan X-Forwarded-Proto).
        if ($request->secure()) {
            $respons->headers->set('Strict-Transport-Security', 'max-age=31536000');
        }

        return $respons;
    }
}
