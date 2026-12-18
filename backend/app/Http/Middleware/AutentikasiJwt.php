<?php

namespace App\Http\Middleware;

use App\Models\Pelanggan;
use App\Support\Respons;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class AutentikasiJwt
{
    /**
     * Memvalidasi token JWT pembeli (guard api) lalu menyimpan pelanggan aktif
     * ke atribut request agar controller tidak perlu tahu cara autentikasinya.
     */
    public function handle(Request $request, Closure $next): Response
    {
        $pelanggan = auth('api')->user();

        if (! $pelanggan instanceof Pelanggan) {
            return Respons::gagal('Token tidak valid atau tidak disertakan', 401);
        }

        $request->attributes->set('pelanggan', $pelanggan);
        $request->attributes->set('peran', 'pembeli');

        return $next($request);
    }
}
