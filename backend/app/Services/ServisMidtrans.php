<?php

namespace App\Services;

use App\Exceptions\GerbangPembayaranException;
use App\Models\Pesanan;
use Closure;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\PendingRequest;
use Illuminate\Http\Client\Response;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;

class ServisMidtrans
{
    /**
     * Pembayaran kedaluwarsa otomatis agar stok pesanan yang tidak dibayar kembali.
     */
    public const KEDALUWARSA_JAM = 24;

    /**
     * Membuat transaksi Snap untuk pesanan dan mengembalikan token serta URL bayar.
     *
     * @return array{token: string, redirect_url: string}
     *
     * @throws GerbangPembayaranException
     */
    public function buatTransaksi(Pesanan $pesanan): array
    {
        $pesanan->loadMissing(['detail', 'kurir', 'pelanggan']);

        $itemDetail = $this->itemDetail($pesanan);

        // Midtrans menolak transaksi bila jumlah item tidak sama dengan gross_amount
        if (array_sum(array_map(fn (array $item) => $item['price'] * $item['quantity'], $itemDetail)) !== $pesanan->total) {
            throw new GerbangPembayaranException('Total pesanan tidak sama dengan jumlah rincian item');
        }

        $respons = $this->panggil(fn (PendingRequest $klien) => $klien->post($this->urlSnap().'/snap/v1/transactions', [
            'transaction_details' => [
                'order_id' => $pesanan->nomor_pesanan,
                'gross_amount' => $pesanan->total,
            ],
            'item_details' => $itemDetail,
            'customer_details' => array_filter([
                'first_name' => Str::limit($pesanan->nama_penerima, 100, ''),
                'email' => $pesanan->pelanggan?->email,
                'phone' => $pesanan->pelanggan?->no_hp,
            ]),
            'expiry' => ['unit' => 'hours', 'duration' => self::KEDALUWARSA_JAM],
        ]));

        if (! $respons->successful() || ! $respons->json('token') || ! $respons->json('redirect_url')) {
            throw new GerbangPembayaranException('Midtrans menolak pembuatan transaksi (HTTP '.$respons->status().')');
        }

        return [
            'token' => (string) $respons->json('token'),
            'redirect_url' => (string) $respons->json('redirect_url'),
        ];
    }

    /**
     * Mengambil status transaksi langsung dari Midtrans (konfirmasi ulang notifikasi).
     *
     * @return array<string, mixed>|null null bila transaksi tidak dikenal Midtrans
     *
     * @throws GerbangPembayaranException
     */
    public function ambilStatus(string $orderId): ?array
    {
        $respons = $this->panggil(fn (PendingRequest $klien) => $klien->get($this->urlApi().'/v2/'.rawurlencode($orderId).'/status'));

        if (! $respons->successful()) {
            throw new GerbangPembayaranException('Status transaksi tidak dapat dibaca (HTTP '.$respons->status().')');
        }

        $data = $respons->json();

        // Midtrans membalas HTTP 200 dengan status_code 404 untuk transaksi yang tidak ada
        return ($data['status_code'] ?? null) === '404' ? null : $data;
    }

    /**
     * Membatalkan transaksi yang belum dibayar. Bernilai false bila Midtrans
     * belum mengenal transaksinya (pembeli belum memilih metode bayar) atau menolak.
     *
     * @throws GerbangPembayaranException
     */
    public function batalkan(string $orderId): bool
    {
        $respons = $this->panggil(fn (PendingRequest $klien) => $klien->post($this->urlApi().'/v2/'.rawurlencode($orderId).'/cancel'));

        return $respons->successful() && (string) $respons->json('status_code') === '200';
    }

    /**
     * Memeriksa signature_key notifikasi: sha512(order_id + status_code + gross_amount + server_key).
     *
     * @param  array<string, mixed>  $payload
     */
    public function tandaTanganSah(array $payload): bool
    {
        $kunci = (string) (config('services.midtrans.signature_key') ?: config('services.midtrans.server_key'));
        $dikirim = $payload['signature_key'] ?? null;

        if ($kunci === '' || ! is_string($dikirim)) {
            return false;
        }

        $seharusnya = hash('sha512', ($payload['order_id'] ?? '').($payload['status_code'] ?? '').($payload['gross_amount'] ?? '').$kunci);

        return hash_equals($seharusnya, $dikirim);
    }

    /**
     * @return list<array{id: string, price: int, quantity: int, name: string}>
     */
    private function itemDetail(Pesanan $pesanan): array
    {
        $item = $pesanan->detail->map(fn ($detail) => [
            'id' => (string) $detail->produk_id,
            'price' => (int) $detail->harga_satuan,
            'quantity' => (int) $detail->jumlah,
            'name' => Str::limit($detail->nama_produk, 50, ''),
        ])->all();

        if ($pesanan->ongkir > 0) {
            $item[] = [
                'id' => 'ONGKIR',
                'price' => (int) $pesanan->ongkir,
                'quantity' => 1,
                'name' => Str::limit('Ongkos kirim '.$pesanan->kurir?->nama, 50, ''),
            ];
        }

        return $item;
    }

    /**
     * Menjalankan permintaan ke Midtrans dengan kredensial server; galat
     * jaringan dan kunci yang belum diisi dijadikan GerbangPembayaranException.
     *
     * @param  Closure(PendingRequest): Response  $aksi
     *
     * @throws GerbangPembayaranException
     */
    private function panggil(Closure $aksi): Response
    {
        $kunci = (string) config('services.midtrans.server_key');

        if ($kunci === '') {
            throw new GerbangPembayaranException('MIDTRANS_SERVER_KEY belum dikonfigurasi');
        }

        try {
            return $aksi(Http::withBasicAuth($kunci, '')->acceptJson()->asJson()->timeout(15));
        } catch (ConnectionException $galat) {
            throw new GerbangPembayaranException('Midtrans tidak dapat dihubungi', 0, $galat);
        }
    }

    private function urlSnap(): string
    {
        return config('services.midtrans.is_production')
            ? 'https://app.midtrans.com'
            : 'https://app.sandbox.midtrans.com';
    }

    private function urlApi(): string
    {
        return config('services.midtrans.is_production')
            ? 'https://api.midtrans.com'
            : 'https://api.sandbox.midtrans.com';
    }
}
