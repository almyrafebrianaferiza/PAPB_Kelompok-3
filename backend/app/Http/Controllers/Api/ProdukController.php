<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Produk;
use App\Support\Respons;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ProdukController extends Controller
{
    /**
     * GET /api/produk (Paginasi Lazy Load, Filter, Cari)
     */
    public function index(Request $request): JsonResponse
    {
        $halaman = (int) $request->query('halaman', 1);
        $perHalaman = (int) $request->query('per_halaman', 10);

        if ($halaman < 1 || $perHalaman < 1 || $perHalaman > 50) {
            return Respons::gagal('Parameter halaman atau per_halaman tidak valid', 422, [
                'halaman' => ['Halaman minimal 1 dan per_halaman antara 1 hingga 50'],
            ]);
        }

        $query = Produk::query();

        if ($request->filled('kategori')) {
            $query->where('kategori', strtolower($request->query('kategori')));
        }

        if ($request->filled('cari')) {
            $cari = strtolower($request->query('cari'));
            $query->where(function ($q) use ($cari) {
                $q->whereRaw('LOWER(nama) LIKE ?', ["%{$cari}%"])
                    ->orWhereRaw('LOWER(merek) LIKE ?', ["%{$cari}%"]);
            });
        }

        // Urutan stabil ID naik
        $offset = ($halaman - 1) * $perHalaman;
        $produk = $query->with('varian')->orderBy('id', 'asc')
            ->skip($offset)
            ->take($perHalaman)
            ->get();

        return Respons::sukses($produk, 'Daftar produk berhasil diambil', 200);
    }

    /**
     * GET /api/produk/{id}
     */
    public function show(int $id): JsonResponse
    {
        $produk = Produk::with('varian')->find($id);

        if (! $produk) {
            return Respons::gagal('Produk tidak ditemukan', 404);
        }

        return Respons::sukses($produk, 'Rincian produk berhasil diambil', 200);
    }
}
