<?php

namespace App\Services;

use App\Enums\StatusPesanan;
use App\Exceptions\GerbangPembayaranException;
use App\Models\LogNotifikasiPembayaran;
use App\Models\Pembayaran;
use App\Models\Pesanan;
use Illuminate\Support\Facades\DB;

class ServisNotifikasiPembayaran
{
    public const STATUS_BERHASIL = ['settlement', 'capture'];

    public const STATUS_GAGAL = ['expire', 'cancel', 'deny', 'failure'];

    /** Awalan order_id dari tombol uji Notification URL di dashboard Midtrans. */
    public const AWALAN_UJI = 'payment_notif_test_';

    public function __construct(
        protected ServisMidtrans $servisMidtrans,
        protected ServisPesanan $servisPesanan,
        protected ServisNotifikasi $servisNotifikasi
    ) {}

    /**
     * Memproses satu notifikasi Midtrans. Setiap notifikasi dicatat di log,
     * signature diperiksa sebelum data disentuh, dan notifikasi ganda tidak
     * mengubah apa pun untuk kedua kalinya.
     *
     * @param  array<string, mixed>  $payload
     * @return array{0: int, 1: string} kode HTTP dan pesan balasan
     */
    public function proses(array $payload): array
    {
        $log = LogNotifikasiPembayaran::create([
            'order_id' => $this->teks($payload['order_id'] ?? null, 50),
            'transaction_status' => $this->teks($payload['transaction_status'] ?? null, 30),
            'status_code' => $this->teks($payload['status_code'] ?? null, 10),
            'gross_amount' => $this->teks($payload['gross_amount'] ?? null, 30),
            'signature_valid' => false,
            'diproses' => false,
            'server' => config('app.nama_server'),
            'payload' => $payload,
        ]);

        if (! $this->servisMidtrans->tandaTanganSah($payload)) {
            return $this->tutup($log, 403, 'Signature tidak valid', 'signature_salah');
        }

        $log->update(['signature_valid' => true]);

        if (str_starts_with((string) $payload['order_id'], self::AWALAN_UJI)) {
            return $this->tutup($log, 200, 'Notifikasi uji diterima', 'notifikasi_uji');
        }

        $pembayaran = Pembayaran::where('order_id', (string) $payload['order_id'])->first();

        if (! $pembayaran) {
            return $this->tutup($log, 404, 'Pesanan tidak ditemukan', 'pesanan_tidak_ada');
        }

        if ($this->nominal($payload['gross_amount'] ?? null) !== $pembayaran->gross_amount) {
            return $this->tutup($log, 422, 'Nominal tidak cocok', 'nominal_tidak_cocok');
        }

        $status = (string) ($payload['transaction_status'] ?? '');
        $berhasil = in_array($status, self::STATUS_BERHASIL, true)
            && ! ($status === 'capture' && ($payload['fraud_status'] ?? 'accept') !== 'accept');
        $gagal = in_array($status, self::STATUS_GAGAL, true);

        if ($berhasil && ! $this->terkonfirmasiGateway($pembayaran)) {
            return $this->tutup($log, 503, 'Status transaksi belum dapat dikonfirmasi', 'konfirmasi_gagal');
        }

        $pesananBaru = null;
        $alasan = null;

        DB::transaction(function () use ($pembayaran, $payload, $status, $berhasil, $gagal, &$pesananBaru, &$alasan) {
            // Penguncian baris pesanan membuat dua notifikasi bersamaan diproses bergantian.
            $pesanan = Pesanan::lockForUpdate()->findOrFail($pembayaran->pesanan_id);
            $menunggu = $pesanan->status === StatusPesanan::MenungguPembayaran->value;

            if ($berhasil) {
                if (! $menunggu) {
                    $alasan = $pesanan->status === StatusPesanan::Dibatalkan->value ? 'pesanan_sudah_dibatalkan' : 'ganda';

                    return;
                }

                $pesananBaru = $this->servisPesanan->ubahStatus(
                    $pesanan->id,
                    StatusPesanan::Dibayar->value,
                    oleh: ServisPesanan::OLEH_GATEWAY
                );
                $pembayaran->update([
                    'status' => $status,
                    'jenis_pembayaran' => $this->teks($payload['payment_type'] ?? null, 50),
                    'dibayar_pada' => now(),
                ]);

                return;
            }

            if ($gagal) {
                if (! $menunggu) {
                    $alasan = 'ganda';

                    return;
                }

                $pesananBaru = $this->servisPesanan->ubahStatus(
                    $pesanan->id,
                    StatusPesanan::Dibatalkan->value,
                    oleh: ServisPesanan::OLEH_GATEWAY
                );
                $pembayaran->update(['status' => $status]);

                return;
            }

            $alasan = $status === 'pending' ? 'pending_dicatat' : 'status_tidak_ditangani';
        });

        $log->update(['diproses' => $pesananBaru !== null, 'alasan' => $alasan]);

        // Pembeli memilih metode bayar setelah pesanan dibatalkan: tutup tagihannya sekarang.
        if ($status === 'pending') {
            $pesanan = Pesanan::findOrFail($pembayaran->pesanan_id);

            if ($pesanan->status === StatusPesanan::Dibatalkan->value) {
                $this->servisPesanan->batalkanTransaksiGateway($pesanan);
            }
        }

        if ($pesananBaru) {
            $this->servisNotifikasi->pesananBerubah($pesananBaru);
        }

        return [200, 'Notifikasi diterima'];
    }

    /**
     * Konfirmasi kedua langsung ke Midtrans sebelum pesanan ditandai dibayar,
     * agar notifikasi yang dipalsukan tidak cukup untuk mengubah status.
     */
    private function terkonfirmasiGateway(Pembayaran $pembayaran): bool
    {
        if (! config('services.midtrans.konfirmasi_status')) {
            return true;
        }

        try {
            $data = $this->servisMidtrans->ambilStatus($pembayaran->order_id);
        } catch (GerbangPembayaranException) {
            return false;
        }

        return $data !== null
            && in_array($data['transaction_status'] ?? null, self::STATUS_BERHASIL, true)
            && $this->nominal($data['gross_amount'] ?? null) === $pembayaran->gross_amount;
    }

    /**
     * @return array{0: int, 1: string}
     */
    private function tutup(LogNotifikasiPembayaran $log, int $kode, string $pesan, string $alasan): array
    {
        $log->update(['diproses' => false, 'alasan' => $alasan]);

        return [$kode, $pesan];
    }

    private function nominal(mixed $nilai): int
    {
        return is_numeric($nilai) ? (int) round((float) $nilai) : -1;
    }

    private function teks(mixed $nilai, int $maks): ?string
    {
        return is_scalar($nilai) ? mb_substr((string) $nilai, 0, $maks) : null;
    }
}
