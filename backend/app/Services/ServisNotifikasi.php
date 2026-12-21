<?php

namespace App\Services;

use App\Models\PerangkatPelanggan;
use App\Models\Pesanan;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

/**
 * Mengirim notifikasi status pesanan ke perangkat pembeli lewat Firebase
 * Cloud Messaging HTTP v1. Kredensial berasal dari file service account
 * (FCM_KREDENSIAL); tanpa file itu layanan ini diam (tidak mengirim apa pun)
 * sehingga aplikasi tetap berjalan di lingkungan pengembangan.
 */
class ServisNotifikasi
{
    public const KUNCI_CACHE_TOKEN = 'fcm_token_akses';

    private const CAKUPAN = 'https://www.googleapis.com/auth/firebase.messaging';

    /**
     * @return array{project_id: string, client_email: string, private_key: string, token_uri?: string}|null
     */
    public function kredensial(): ?array
    {
        $jalur = config('services.fcm.kredensial');

        if (! is_string($jalur) || $jalur === '' || ! is_readable($jalur)) {
            return null;
        }

        $data = json_decode((string) file_get_contents($jalur), true);

        return is_array($data) && isset($data['project_id'], $data['client_email'], $data['private_key'])
            ? $data
            : null;
    }

    public function aktif(): bool
    {
        return $this->kredensial() !== null;
    }

    /**
     * Isi notifikasi untuk status pesanan terbaru; null bila tidak perlu dikabarkan.
     *
     * @return array{judul: string, isi: string}|null
     */
    public function isiUntuk(Pesanan $pesanan): ?array
    {
        $nomor = $pesanan->nomor_pesanan;

        return match ($pesanan->status) {
            'dibayar' => ['judul' => 'Pembayaran diterima', 'isi' => "Pembayaran {$nomor} berhasil diterima."],
            'diproses' => ['judul' => 'Pesanan dikemas', 'isi' => "Pesanan {$nomor} sedang disiapkan penjual."],
            'dikirim' => ['judul' => 'Pesanan dikirim', 'isi' => "Pesanan {$nomor} dalam perjalanan. Resi: {$pesanan->nomor_resi}."],
            'selesai' => ['judul' => 'Pesanan selesai', 'isi' => "Terima kasih! Pesanan {$nomor} telah selesai."],
            'dibatalkan' => ['judul' => 'Pesanan dibatalkan', 'isi' => "Pesanan {$nomor} dibatalkan oleh penjual."],
            default => null,
        };
    }

    /**
     * Dipanggil setelah penjual mengubah pesanan. Kegagalan hanya dicatat:
     * notifikasi tidak boleh membatalkan perubahan status yang sudah tersimpan.
     */
    public function pesananBerubah(Pesanan $pesanan): int
    {
        $isi = $this->isiUntuk($pesanan);

        if ($isi === null) {
            return 0;
        }

        return $this->kirimKePelanggan($pesanan->pelanggan_id, $isi['judul'], $isi['isi'], [
            'jenis' => 'pesanan',
            'pesanan_id' => (string) $pesanan->id,
            'status' => $pesanan->status,
        ]);
    }

    /**
     * Mengabarkan posisi terbaru paket yang sedang dikirim.
     */
    public function posisiPaket(Pesanan $pesanan, string $catatan): int
    {
        return $this->kirimKePelanggan($pesanan->pelanggan_id, "Posisi paket {$pesanan->nomor_pesanan}", $catatan, [
            'jenis' => 'pesanan',
            'pesanan_id' => (string) $pesanan->id,
            'status' => $pesanan->status,
        ]);
    }

    /**
     * @param  array<string, string>  $data
     * @return int Jumlah perangkat yang berhasil dikirimi
     */
    public function kirimKePelanggan(int $pelangganId, string $judul, string $isi, array $data = []): int
    {
        $kredensial = $this->kredensial();
        $perangkat = PerangkatPelanggan::where('pelanggan_id', $pelangganId)->get();

        if ($kredensial === null || $perangkat->isEmpty()) {
            return 0;
        }

        try {
            $tokenAkses = $this->tokenAkses($kredensial);
        } catch (\Throwable $galat) {
            Log::warning('FCM: gagal mendapatkan token akses', ['galat' => $galat->getMessage()]);

            return 0;
        }

        $url = "https://fcm.googleapis.com/v1/projects/{$kredensial['project_id']}/messages:send";
        $terkirim = 0;

        foreach ($perangkat as $satu) {
            try {
                $respons = Http::withToken($tokenAkses)->timeout(5)->post($url, [
                    'message' => [
                        'token' => $satu->token,
                        'notification' => ['title' => $judul, 'body' => $isi],
                        'data' => $data,
                        'android' => [
                            'priority' => 'high',
                            'notification' => ['channel_id' => 'pesanan'],
                        ],
                    ],
                ]);
            } catch (\Throwable $galat) {
                Log::warning('FCM: permintaan gagal', ['galat' => $galat->getMessage()]);

                continue;
            }

            if ($respons->successful()) {
                $terkirim++;
            } elseif ($this->tokenTidakBerlaku($respons->json())) {
                // Aplikasi dihapus / token kedaluwarsa: berhenti mengirim ke sana
                $satu->delete();
            } else {
                Log::warning('FCM: pengiriman ditolak', ['status' => $respons->status(), 'badan' => $respons->body()]);
            }
        }

        return $terkirim;
    }

    /**
     * @param  array<string, mixed>|null  $badan
     */
    private function tokenTidakBerlaku(?array $badan): bool
    {
        $status = $badan['error']['status'] ?? null;
        $kodeFcm = collect($badan['error']['details'] ?? [])->pluck('errorCode')->filter()->first();

        return $status === 'NOT_FOUND' || $kodeFcm === 'UNREGISTERED';
    }

    /**
     * Token OAuth2 akun layanan (berlaku 1 jam), disimpan di cache 55 menit.
     *
     * @param  array{client_email: string, private_key: string, token_uri?: string}  $kredensial
     */
    public function tokenAkses(array $kredensial): string
    {
        return Cache::remember(self::KUNCI_CACHE_TOKEN, now()->addMinutes(55), function () use ($kredensial) {
            $uriToken = $kredensial['token_uri'] ?? 'https://oauth2.googleapis.com/token';

            $respons = Http::asForm()->timeout(5)->post($uriToken, [
                'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
                'assertion' => $this->buatJwt($kredensial, $uriToken),
            ])->throw();

            return (string) $respons->json('access_token');
        });
    }

    /**
     * JWT RS256 untuk alur OAuth2 akun layanan Google.
     *
     * @param  array{client_email: string, private_key: string}  $kredensial
     */
    public function buatJwt(array $kredensial, string $audiens): string
    {
        $sekarang = time();
        $bagian = [
            $this->base64Url((string) json_encode(['alg' => 'RS256', 'typ' => 'JWT'])),
            $this->base64Url((string) json_encode([
                'iss' => $kredensial['client_email'],
                'scope' => self::CAKUPAN,
                'aud' => $audiens,
                'iat' => $sekarang,
                'exp' => $sekarang + 3600,
            ])),
        ];

        if (! openssl_sign(implode('.', $bagian), $tandaTangan, $kredensial['private_key'], OPENSSL_ALGO_SHA256)) {
            throw new \RuntimeException('Kunci privat akun layanan FCM tidak valid');
        }

        $bagian[] = $this->base64Url($tandaTangan);

        return implode('.', $bagian);
    }

    private function base64Url(string $isi): string
    {
        return rtrim(strtr(base64_encode($isi), '+/', '-_'), '=');
    }
}
