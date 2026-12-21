<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Pelanggan;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;
use Illuminate\View\View;

class PelangganController extends Controller
{
    /**
     * Menampilkan daftar akun pembeli dengan pencarian nama atau email.
     */
    public function index(Request $request): View
    {
        $cari = trim((string) $request->query('cari'));

        $pelanggan = Pelanggan::query()
            ->withCount('pesanan')
            ->when($cari !== '', fn ($query) => $query->where(
                fn ($sub) => $sub->where('nama', 'like', "%{$cari}%")->orWhere('email', 'like', "%{$cari}%")
            ))
            ->orderByDesc('id')
            ->paginate(20)
            ->withQueryString();

        return view('admin.pelanggan.index', [
            'judulHalaman' => 'Pelanggan',
            'pelanggan' => $pelanggan,
            'cari' => $cari,
        ]);
    }

    /**
     * Mengganti kata sandi pembeli yang lupa dengan kata sandi sementara.
     * Kata sandi hanya ditampilkan sekali lewat flash session dan tidak dicatat di log.
     */
    public function resetKataSandi(Pelanggan $pelanggan): RedirectResponse
    {
        $sandiSementara = Str::password(12, symbols: false);

        $pelanggan->update(['password' => $sandiSementara]);

        Log::info('Kata sandi pelanggan direset admin', [
            'pelanggan_id' => $pelanggan->id,
            'admin' => session('admin_email'),
        ]);

        return back()->with('sandi_sementara', [
            'nama' => $pelanggan->nama,
            'email' => $pelanggan->email,
            'sandi' => $sandiSementara,
        ]);
    }
}
