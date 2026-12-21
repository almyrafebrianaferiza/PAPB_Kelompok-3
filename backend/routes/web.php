<?php

use App\Http\Controllers\Admin\AuthController;
use App\Http\Controllers\Admin\DashboardController;
use App\Http\Controllers\Admin\LogNotifikasiController;
use App\Http\Controllers\Admin\PelangganController;
use App\Http\Controllers\Admin\PesananController;
use App\Http\Controllers\Admin\ProdukController;
use App\Http\Controllers\Admin\UnitProdukController;
use App\Http\Middleware\PastikanAdmin;
use Illuminate\Support\Facades\Route;

// Web hanya untuk penjual: tamu diteruskan PastikanAdmin ke halaman masuk.
Route::get('/', fn () => redirect()->route('admin.dashboard'));

// Dokumentasi API (Swagger UI), spesifikasinya di public/openapi.json
Route::view('/api/documentation', 'swagger')->name('swagger');

Route::prefix('admin')->name('admin.')->group(function (): void {
    Route::get('masuk', [AuthController::class, 'formulir'])->name('masuk');
    Route::post('masuk', [AuthController::class, 'masuk'])->name('masuk.proses');

    Route::middleware(PastikanAdmin::class)->group(function (): void {
        Route::get('/', [DashboardController::class, 'index'])->name('dashboard');

        Route::get('pesanan', [PesananController::class, 'index'])->name('pesanan.index');
        Route::get('pesanan/{pesanan}', [PesananController::class, 'show'])->name('pesanan.show');
        Route::post('pesanan/{pesanan}/status', [PesananController::class, 'ubahStatus'])->name('pesanan.status');
        Route::post('pesanan/{pesanan}/resi', [PesananController::class, 'simpanResi'])->name('pesanan.resi');
        Route::post('pesanan/{pesanan}/posisi', [PesananController::class, 'tambahPosisi'])->name('pesanan.posisi');
        Route::post('pesanan/{pesanan}/foto-bukti', [PesananController::class, 'unggahFotoBukti'])->name('pesanan.foto-bukti');

        Route::get('log-notifikasi', [LogNotifikasiController::class, 'index'])->name('log-notifikasi.index');

        Route::get('pelanggan', [PelangganController::class, 'index'])->name('pelanggan.index');
        Route::post('pelanggan/{pelanggan}/reset-sandi', [PelangganController::class, 'resetKataSandi'])->name('pelanggan.reset-sandi');

        Route::get('produk', [ProdukController::class, 'index'])->name('produk.index');
        Route::get('produk/create', [ProdukController::class, 'create'])->name('produk.create');
        Route::post('produk', [ProdukController::class, 'store'])->name('produk.store');
        Route::get('produk/{produk}/edit', [ProdukController::class, 'edit'])->name('produk.edit');
        Route::put('produk/{produk}', [ProdukController::class, 'update'])->name('produk.update');
        Route::delete('produk/{produk}', [ProdukController::class, 'destroy'])->name('produk.destroy');

        Route::get('unit', [UnitProdukController::class, 'index'])->name('unit.index');
        Route::post('unit/{unit}/status', [UnitProdukController::class, 'ubahStatus'])->name('unit.status');

        Route::post('keluar', [AuthController::class, 'keluar'])->name('keluar');
    });
});
