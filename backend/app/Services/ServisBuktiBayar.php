<?php

namespace App\Services;

use App\Enums\StatusPesanan;
use App\Exceptions\BentrokException;
use App\Models\Pesanan;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class ServisBuktiBayar
{
    /**
     * Bukti transfer adalah data keuangan: disimpan di disk privat dan hanya
     * dialirkan lewat rute yang memeriksa pemilik pesanan atau sesi admin.
     */
    public const DISK = 'local';

    public const SISI_MAKSIMAL = 1280;

    public const KUALITAS_JPEG = 80;

    public function __construct(
        protected ServisPesanan $servisPesanan
    ) {}

    /**
     * Menyimpan bukti transfer lalu memindahkan pesanan ke menunggu_konfirmasi.
     *
     * $abaikanUlangan: klien yang mengirim kunci idempoten dan mengulang
     * unggahan untuk pesanan yang sudah menunggu konfirmasi dibalas dengan
     * pesanan apa adanya, tanpa menyimpan file kedua.
     */
    public function unggah(int $pesananId, UploadedFile $berkas, bool $abaikanUlangan = false): Pesanan
    {
        // Diproses di luar transaksi agar baris pesanan tidak terkunci
        // selama gambar diperkecil.
        $isiJpeg = $this->kecilkan($berkas);
        $jalur = 'bukti-bayar/'.$pesananId.'-'.Str::random(20).'.jpg';
        Storage::disk(self::DISK)->put($jalur, $isiJpeg);

        try {
            return DB::transaction(function () use ($pesananId, $jalur, $abaikanUlangan) {
                $pesanan = Pesanan::with('metodePembayaran')->lockForUpdate()->findOrFail($pesananId);
                $status = StatusPesanan::from($pesanan->status);

                if ($pesanan->metodePembayaran?->kode !== 'transfer_manual') {
                    throw ValidationException::withMessages([
                        'bukti' => 'Bukti transfer hanya untuk pesanan dengan metode transfer manual.',
                    ]);
                }

                if ($abaikanUlangan && $status === StatusPesanan::MenungguKonfirmasi && $pesanan->bukti_bayar_path) {
                    Storage::disk(self::DISK)->delete($jalur);

                    return $pesanan;
                }

                if ($status !== StatusPesanan::MenungguPembayaran) {
                    throw new BentrokException(
                        "Bukti tidak dapat diunggah untuk pesanan berstatus {$pesanan->status}"
                    );
                }

                $pesanan->update([
                    'bukti_bayar_path' => $jalur,
                    'bukti_bayar_diunggah_pada' => now(),
                    'catatan_penolakan_bukti' => null,
                ]);

                return $this->servisPesanan->ubahStatus($pesanan->id, StatusPesanan::MenungguKonfirmasi->value);
            });
        } catch (\Throwable $galat) {
            Storage::disk(self::DISK)->delete($jalur);

            throw $galat;
        }
    }

    /**
     * Penjual menolak bukti (nominal salah, buram, dll.): file dihapus,
     * pesanan kembali menunggu pembayaran beserta catatan untuk pembeli.
     */
    public function tolak(int $pesananId, string $catatan): Pesanan
    {
        $jalurLama = null;

        $pesanan = DB::transaction(function () use ($pesananId, $catatan, &$jalurLama) {
            $pesanan = Pesanan::lockForUpdate()->findOrFail($pesananId);

            if ($pesanan->status !== StatusPesanan::MenungguKonfirmasi->value || ! $pesanan->bukti_bayar_path) {
                throw new BentrokException('Hanya bukti yang sedang menunggu konfirmasi yang dapat ditolak');
            }

            $jalurLama = $pesanan->bukti_bayar_path;
            $pesanan->update([
                'status' => StatusPesanan::MenungguPembayaran->value,
                'bukti_bayar_path' => null,
                'bukti_bayar_diunggah_pada' => null,
                'catatan_penolakan_bukti' => $catatan,
            ]);

            return $pesanan;
        });

        Storage::disk(self::DISK)->delete($jalurLama);

        return $pesanan;
    }

    /**
     * Memperkecil gambar ke sisi terpanjang 1280 px dan menyimpannya sebagai
     * JPEG agar penyimpanan server tetap hemat apa pun kiriman kliennya.
     */
    public function kecilkan(UploadedFile $berkas): string
    {
        $isi = (string) file_get_contents($berkas->getRealPath());
        $gambar = @imagecreatefromstring($isi);

        if ($gambar === false) {
            throw ValidationException::withMessages(['bukti' => 'Gambar bukti tidak dapat dibaca.']);
        }

        $gambar = $this->luruskanOrientasi($gambar, $berkas);

        $lebar = imagesx($gambar);
        $tinggi = imagesy($gambar);
        $skala = min(1, self::SISI_MAKSIMAL / max($lebar, $tinggi));

        if ($skala < 1) {
            $gambar = imagescale($gambar, (int) round($lebar * $skala), (int) round($tinggi * $skala));
        }

        // PNG transparan diberi latar putih agar tidak menjadi hitam di JPEG.
        $kanvas = imagecreatetruecolor(imagesx($gambar), imagesy($gambar));
        imagefill($kanvas, 0, 0, imagecolorallocate($kanvas, 255, 255, 255));
        imagecopy($kanvas, $gambar, 0, 0, 0, 0, imagesx($gambar), imagesy($gambar));

        ob_start();
        imagejpeg($kanvas, null, self::KUALITAS_JPEG);

        return (string) ob_get_clean();
    }

    /**
     * Foto kamera menyimpan rotasi di EXIF; GD mengabaikannya, jadi piksel
     * diputar dulu agar bukti tidak tampil miring.
     */
    private function luruskanOrientasi(\GdImage $gambar, UploadedFile $berkas): \GdImage
    {
        if (! function_exists('exif_read_data') || ! in_array($berkas->getMimeType(), ['image/jpeg', 'image/jpg'], true)) {
            return $gambar;
        }

        $exif = @exif_read_data($berkas->getRealPath());
        $sudut = match ($exif['Orientation'] ?? 1) {
            3 => 180,
            6 => -90,
            8 => 90,
            default => 0,
        };

        return $sudut === 0 ? $gambar : imagerotate($gambar, $sudut, 0);
    }
}
