<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\LogNotifikasiPembayaran;
use Illuminate\Http\Request;
use Illuminate\View\View;

class LogNotifikasiController extends Controller
{
    /**
     * Menampilkan semua notifikasi payment gateway, termasuk yang ditolak dan ganda.
     */
    public function index(Request $request): View
    {
        $filter = in_array($request->query('filter'), ['tidak_valid', 'ganda'], true)
            ? $request->query('filter')
            : null;
        $cari = trim((string) $request->query('cari'));

        $log = LogNotifikasiPembayaran::query()
            ->when($filter === 'tidak_valid', fn ($query) => $query->where('signature_valid', false))
            ->when($filter === 'ganda', fn ($query) => $query->where('alasan', 'ganda'))
            ->when($cari !== '', fn ($query) => $query->where('order_id', 'like', "%{$cari}%"))
            ->orderByDesc('id')
            ->paginate(20)
            ->withQueryString();

        return view('admin.log-notifikasi.index', [
            'judulHalaman' => 'Log Notifikasi Pembayaran',
            'log' => $log,
            'filter' => $filter,
            'cari' => $cari,
        ]);
    }
}
