<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CheckoutController;
use App\Http\Controllers\Api\KeranjangController;
use App\Http\Controllers\Api\KesehatanController;
use App\Http\Controllers\Api\KurirController;
use App\Http\Controllers\Api\MetodePembayaranController;
use App\Http\Controllers\Api\NotifikasiMidtransController;
use App\Http\Controllers\Api\PembayaranController;
use App\Http\Controllers\Api\PerangkatController;
use App\Http\Controllers\Api\PesananController;
use App\Http\Controllers\Api\ProdukController;
use App\Http\Middleware\AutentikasiJwt;
use App\Http\Middleware\MiddlewareDemo;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| REST API Routes Toko Online Zenvorā (15 Endpoint Resmi)
|--------------------------------------------------------------------------
*/

// Autentikasi JWT: daftar dan masuk publik; sisanya wajib membawa token.
Route::prefix('auth')->middleware(MiddlewareDemo::class)->group(function () {
    Route::post('/daftar', [AuthController::class, 'daftar'])->middleware('throttle:10,1');
    Route::post('/masuk', [AuthController::class, 'masuk'])->middleware('throttle:10,1');

    Route::middleware('auth:api')->group(function () {
        Route::get('/saya', [AuthController::class, 'saya']);
        Route::patch('/saya', [AuthController::class, 'ubahProfil']);
        Route::post('/keluar', [AuthController::class, 'keluar']);
        Route::post('/segarkan', [AuthController::class, 'segarkan']);
    });
});

// Pemeriksaan server untuk proxy dan demo: publik.
Route::get('/kesehatan', KesehatanController::class);

// Webhook payment gateway: publik, keasliannya diperiksa lewat signature_key.
Route::post('/pembayaran/notifikasi', NotifikasiMidtransController::class);

Route::middleware([MiddlewareDemo::class, AutentikasiJwt::class])->group(function () {
    // 1-2: Katalog produk (baca saja; mutasi hanya lewat web admin)
    Route::get('/produk', [ProdukController::class, 'index']);
    Route::get('/produk/{id}', [ProdukController::class, 'show']);

    // 6-9: Keranjang Belanja
    Route::get('/keranjang', [KeranjangController::class, 'index']);
    Route::post('/keranjang', [KeranjangController::class, 'store']);
    Route::put('/keranjang/{id}', [KeranjangController::class, 'update']);
    Route::delete('/keranjang/{id}', [KeranjangController::class, 'destroy']);

    // 10: Kurir Internal & Estimasi Ongkos Kirim
    Route::get('/kurir', [KurirController::class, 'index']);

    // 11: Checkout Transaksional & Idempoten
    Route::post('/checkout', [CheckoutController::class, 'store']);

    // 12-14: Pesanan & Manajemen Status
    Route::get('/pesanan', [PesananController::class, 'index']);
    Route::get('/pesanan/{id}', [PesananController::class, 'show']);
    Route::patch('/pesanan/{id}/status', [PesananController::class, 'ubahStatus']);
    Route::get('/pesanan/{id}/lacak', [PesananController::class, 'lacak'])->whereNumber('id');

    // 14b: Transaksi Midtrans Snap untuk pesanan
    Route::post('/pesanan/{id}/bayar', [PembayaranController::class, 'bayar']);

    // 16: Token FCM perangkat untuk notifikasi status pesanan
    Route::post('/perangkat', [PerangkatController::class, 'store']);

    // 15: Metode Pembayaran Simulasi
    Route::get('/metode-pembayaran', [MetodePembayaranController::class, 'index']);
});
