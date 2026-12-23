<?php

namespace App\Services;

use App\Enums\StatusPesanan;
use App\Models\KurirSimulasi;
use App\Models\PengirimanSimulasi;
use App\Models\Pesanan;
use App\Models\RiwayatStatusPesanan;
use Carbon\CarbonImmutable;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;

/**
 * Simulasi perjalanan kurir fiktif dari toko ke alamat penerima.
 *
 * Posisi tidak disimpan oleh proses yang terus berjalan, melainkan dihitung
 * dari waktu yang sudah berlalu sepanjang rute tersimpan. Hasilnya sama di
 * server mana pun, tidak kembali ke awal saat halaman dibuka ulang, dan
 * berhenti dengan sendirinya di 100%.
 */
class ServisSimulasiPengiriman
{
    /** Nilai kolom `oleh` pada riwayat status yang ditulis simulasi. */
    public const OLEH = 'simulasi';

    public const LABEL = 'Simulasi Pengiriman';

    private const LABEL_STATUS = [
        PengirimanSimulasi::STATUS_DISIAPKAN => 'Paket disiapkan',
        PengirimanSimulasi::STATUS_DIAMBIL => 'Kurir mengambil paket',
        PengirimanSimulasi::STATUS_PERJALANAN => 'Paket dalam perjalanan',
        PengirimanSimulasi::STATUS_HAMPIR_SAMPAI => 'Kurir hampir sampai',
        PengirimanSimulasi::STATUS_TIBA => 'Paket telah tiba',
    ];

    private const LABEL_KENDARAAN = [
        'motor' => 'Sepeda motor',
        'mobil_box' => 'Mobil box',
    ];

    public function __construct(
        protected ServisPeta $servisPeta
    ) {}

    /**
     * Memulai simulasi saat pesanan dikirim. Aman dipanggil berulang:
     * simulasi yang sudah ada dikembalikan apa adanya.
     */
    public function mulai(Pesanan $pesanan): PengirimanSimulasi
    {
        $ada = PengirimanSimulasi::where('pesanan_id', $pesanan->id)->first();
        if ($ada) {
            return $ada;
        }

        $zona = in_array($pesanan->zona_tujuan, ['kota', 'jawa', 'nusantara'], true) ? $pesanan->zona_tujuan : 'kota';
        $kendaraan = (string) config("pengiriman.simulasi.kendaraan.{$zona}", 'motor');
        $kurir = KurirSimulasi::where('aktif', true)->where('kendaraan', $kendaraan)->inRandomOrder()->first()
            ?? KurirSimulasi::where('aktif', true)->inRandomOrder()->firstOrFail();

        $latToko = (float) config('pengiriman.toko.lat');
        $lngToko = (float) config('pengiriman.toko.lng');
        $tujuan = $this->tentukanTujuan($pesanan);

        $rute = null;
        $jarak = 0;
        $sumber = PengirimanSimulasi::SUMBER_TANPA_PETA;

        if ($tujuan !== null) {
            $osrm = $this->servisPeta->rute($latToko, $lngToko, $tujuan[0], $tujuan[1]);

            if ($osrm !== null) {
                $rute = $osrm['titik'];
                $jarak = $osrm['jarak_meter'];
                $sumber = PengirimanSimulasi::SUMBER_OSRM;
            } else {
                $rute = $this->servisPeta->rutePerkiraan($latToko, $lngToko, $tujuan[0], $tujuan[1], $pesanan->id);
                $jarak = (int) round($this->servisPeta->panjangRute($rute));
                $sumber = PengirimanSimulasi::SUMBER_PERKIRAAN;
            }
        }

        // Durasi demo per zona, divariasikan ±10% per pesanan agar tidak seragam.
        $durasiDasar = (int) config("pengiriman.simulasi.durasi_detik.{$zona}", 300);
        $durasi = max(60, (int) round($durasiDasar * (0.9 + (($pesanan->id * 7919) % 21) / 100)));

        try {
            return PengirimanSimulasi::create([
                'pesanan_id' => $pesanan->id,
                'kurir_simulasi_id' => $kurir->id,
                'kendaraan' => $kurir->kendaraan,
                'lat_asal' => $latToko,
                'lng_asal' => $lngToko,
                'lat_tujuan' => $tujuan[0] ?? null,
                'lng_tujuan' => $tujuan[1] ?? null,
                'rute' => $rute,
                'sumber_rute' => $sumber,
                'jarak_meter' => $jarak,
                'durasi_detik' => $durasi,
                'mulai_pada' => now(),
                'status' => PengirimanSimulasi::STATUS_DISIAPKAN,
                'progres' => 0,
                'lat_terakhir' => $latToko,
                'lng_terakhir' => $lngToko,
            ]);
        } catch (UniqueConstraintViolationException) {
            // Dua server memulai bersamaan: pakai yang sudah tersimpan lebih dulu.
            return PengirimanSimulasi::where('pesanan_id', $pesanan->id)->firstOrFail();
        }
    }

    /**
     * Menghitung keadaan saat ini lalu menyimpannya: posisi terakhir, progres,
     * dan setiap tahap baru dicatat tepat sekali di riwayat status pesanan.
     */
    public function sinkronkan(PengirimanSimulasi $simulasi): PengirimanSimulasi
    {
        return DB::transaction(function () use ($simulasi) {
            $simulasi = PengirimanSimulasi::with('kurir', 'pesanan')->lockForUpdate()->findOrFail($simulasi->id);
            $keadaan = $this->hitung($simulasi);

            $urutan = PengirimanSimulasi::URUTAN_STATUS;
            $indeksLama = array_search($simulasi->status, $urutan, true);
            $indeksBaru = array_search($keadaan['status'], $urutan, true);

            for ($i = $indeksLama + 1; $i <= $indeksBaru; $i++) {
                $this->catatTahap($simulasi, $urutan[$i]);
            }

            $simulasi->update([
                'status' => $keadaan['status'],
                'progres' => (int) floor($keadaan['fraksi'] * 100),
                'lat_terakhir' => $keadaan['posisi'][0] ?? $simulasi->lat_terakhir,
                'lng_terakhir' => $keadaan['posisi'][1] ?? $simulasi->lng_terakhir,
                'tiba_pada' => $keadaan['status'] === PengirimanSimulasi::STATUS_TIBA
                    ? ($simulasi->tiba_pada ?? $this->waktuTahap($simulasi, 1.0))
                    : null,
            ]);

            return $simulasi;
        });
    }

    /**
     * Data halaman lacak untuk pembeli. Pesanan berstatus dikirim tanpa
     * simulasi (mis. dikirim sebelum fitur ini ada) langsung dimulai.
     *
     * @return array<string, mixed>
     */
    public function rincianLacak(Pesanan $pesanan): array
    {
        $pesanan->loadMissing('detail', 'riwayatStatus', 'pengirimanSimulasi.kurir');
        $simulasi = $pesanan->pengirimanSimulasi;

        if ($simulasi === null && $pesanan->status === StatusPesanan::Dikirim->value) {
            $simulasi = $this->mulai($pesanan);
        }

        if ($simulasi !== null) {
            $simulasi = $this->sinkronkan($simulasi)->load('kurir');
        }

        $keadaan = $simulasi ? $this->hitung($simulasi) : null;

        return [
            'label' => self::LABEL,
            'tersedia' => $simulasi !== null,
            'pesanan' => [
                'id' => $pesanan->id,
                'nomor_pesanan' => $pesanan->nomor_pesanan,
                'status' => $pesanan->status,
                'nama_penerima' => $pesanan->nama_penerima,
                'alamat_penerima' => $pesanan->alamat_penerima,
                'kota_tujuan' => $pesanan->kota_tujuan,
                'item' => $pesanan->detail->map(fn ($detail) => [
                    'nama_produk' => $detail->nama_produk,
                    'jumlah' => $detail->jumlah,
                ])->values()->all(),
            ],
            'toko' => [
                'nama' => config('pengiriman.toko.nama'),
                'alamat' => config('pengiriman.toko.alamat'),
                'lat' => (float) config('pengiriman.toko.lat'),
                'lng' => (float) config('pengiriman.toko.lng'),
            ],
            'tujuan' => $simulasi?->lat_tujuan !== null
                ? ['lat' => $simulasi->lat_tujuan, 'lng' => $simulasi->lng_tujuan]
                : ($pesanan->lat_penerima !== null ? ['lat' => $pesanan->lat_penerima, 'lng' => $pesanan->lng_penerima] : null),
            'kurir' => $simulasi ? [
                'nama' => $simulasi->kurir->nama,
                'kode' => $simulasi->kurir->kode,
                'kendaraan' => $simulasi->kendaraan,
                'kendaraan_label' => self::LABEL_KENDARAAN[$simulasi->kendaraan] ?? $simulasi->kendaraan,
                'plat_nomor' => $simulasi->kurir->plat_nomor,
            ] : null,
            'perjalanan' => $simulasi ? [
                'status' => $keadaan['status'],
                'status_label' => self::LABEL_STATUS[$keadaan['status']],
                'progres' => round($keadaan['fraksi'] * 100, 1),
                'posisi' => $keadaan['posisi'] ? ['lat' => $keadaan['posisi'][0], 'lng' => $keadaan['posisi'][1]] : null,
                'rute' => $simulasi->rute ?? [],
                'sumber_rute' => $simulasi->sumber_rute,
                'jarak_meter' => $simulasi->jarak_meter,
                'sisa_meter' => $keadaan['sisa_meter'],
                'durasi_detik' => $simulasi->durasi_detik,
                'sisa_detik' => $keadaan['sisa_detik'],
                'mulai_pada' => $simulasi->mulai_pada->toISOString(),
                'eta' => $this->waktuTahap($simulasi, 1.0)->toISOString(),
            ] : null,
            'linimasa' => $this->linimasa($pesanan, $simulasi, $keadaan),
            'waktu_server' => now()->toISOString(),
        ];
    }

    /**
     * Keadaan simulasi pada saat ini, tanpa menulis apa pun.
     *
     * @return array{fraksi: float, status: string, posisi: array{0: float, 1: float}|null, sisa_meter: int, sisa_detik: int}
     */
    public function hitung(PengirimanSimulasi $simulasi): array
    {
        $durasi = max(1, $simulasi->durasi_detik);
        $berlalu = max(0, $simulasi->mulai_pada->diffInSeconds(now(), false));
        $fraksi = min(1.0, $berlalu / $durasi);

        // Pembeli sudah mengonfirmasi diterima: perjalanan dianggap selesai.
        if ($simulasi->pesanan?->status === StatusPesanan::Selesai->value) {
            $fraksi = 1.0;
        }

        $rute = $simulasi->rute ?? [];

        return [
            'fraksi' => $fraksi,
            'status' => $this->statusUntuk($fraksi, $simulasi->jarak_meter),
            'posisi' => count($rute) >= 2 ? $this->titikPada($rute, $fraksi) : null,
            'sisa_meter' => (int) round($simulasi->jarak_meter * (1 - $fraksi)),
            'sisa_detik' => (int) ceil($durasi * (1 - $fraksi)),
        ];
    }

    private function statusUntuk(float $fraksi, int $jarakMeter): string
    {
        return match (true) {
            $fraksi >= 1.0 => PengirimanSimulasi::STATUS_TIBA,
            $fraksi >= $this->ambangHampirSampai($jarakMeter) => PengirimanSimulasi::STATUS_HAMPIR_SAMPAI,
            $fraksi >= $this->ambangDiambil() => PengirimanSimulasi::STATUS_PERJALANAN,
            default => PengirimanSimulasi::STATUS_DIAMBIL,
        };
    }

    private function ambangDiambil(): float
    {
        return (int) config('pengiriman.simulasi.diambil_persen', 5) / 100;
    }

    /**
     * "Hampir sampai" bila progres ≥ persen ambang atau sisa jarak ≤ ambang meter.
     */
    private function ambangHampirSampai(int $jarakMeter): float
    {
        $ambang = (int) config('pengiriman.simulasi.hampir_sampai_persen', 85) / 100;

        if ($jarakMeter > 0) {
            $ambang = min($ambang, 1 - (int) config('pengiriman.simulasi.hampir_sampai_meter', 1000) / $jarakMeter);
        }

        return max($this->ambangDiambil() + 0.05, $ambang);
    }

    /**
     * Titik pada rute setelah menempuh fraksi tertentu dari panjang totalnya.
     *
     * @param  list<array{0: float, 1: float}>  $rute
     * @return array{0: float, 1: float}
     */
    private function titikPada(array $rute, float $fraksi): array
    {
        $kumulatif = [0.0];
        for ($i = 1, $n = count($rute); $i < $n; $i++) {
            $kumulatif[$i] = $kumulatif[$i - 1] + $this->servisPeta->jarak($rute[$i - 1], $rute[$i]);
        }

        $target = $fraksi * end($kumulatif);

        for ($i = 1, $n = count($rute); $i < $n; $i++) {
            if ($kumulatif[$i] >= $target) {
                $panjang = $kumulatif[$i] - $kumulatif[$i - 1];
                $t = $panjang > 0 ? ($target - $kumulatif[$i - 1]) / $panjang : 0;

                return [
                    round($rute[$i - 1][0] + ($rute[$i][0] - $rute[$i - 1][0]) * $t, 7),
                    round($rute[$i - 1][1] + ($rute[$i][1] - $rute[$i - 1][1]) * $t, 7),
                ];
            }
        }

        return [(float) end($rute)[0], (float) end($rute)[1]];
    }

    private function waktuTahap(PengirimanSimulasi $simulasi, float $fraksi): CarbonImmutable
    {
        return CarbonImmutable::parse($simulasi->mulai_pada)->addSeconds((int) round($simulasi->durasi_detik * $fraksi));
    }

    /**
     * Mencatat satu tahap ke riwayat status pesanan dengan waktu tahap itu
     * dicapai (bukan waktu sinkronisasi), agar linimasa tetap urut.
     */
    private function catatTahap(PengirimanSimulasi $simulasi, string $tahap): void
    {
        $toko = config('pengiriman.toko.nama');
        $kurir = $simulasi->kurir;

        [$catatan, $fraksi] = match ($tahap) {
            PengirimanSimulasi::STATUS_DIAMBIL => ["[Simulasi] Kurir {$kurir->nama} ({$kurir->kode}) mengambil paket di {$toko}.", 0.0],
            PengirimanSimulasi::STATUS_PERJALANAN => ['[Simulasi] Paket dalam perjalanan menuju alamat penerima.', $this->ambangDiambil()],
            PengirimanSimulasi::STATUS_HAMPIR_SAMPAI => ['[Simulasi] Kurir hampir sampai di alamat tujuan.', $this->ambangHampirSampai($simulasi->jarak_meter)],
            PengirimanSimulasi::STATUS_TIBA => ['[Simulasi] Paket telah tiba di alamat tujuan. Silakan konfirmasi pesanan diterima.', 1.0],
            default => [null, 0.0],
        };

        if ($catatan === null) {
            return;
        }

        $riwayat = new RiwayatStatusPesanan([
            'pesanan_id' => $simulasi->pesanan_id,
            'status_dari' => StatusPesanan::Dikirim->value,
            'status_ke' => StatusPesanan::Dikirim->value,
            'oleh' => self::OLEH,
            'catatan' => $catatan,
        ]);
        $riwayat->created_at = $this->waktuTahap($simulasi, $fraksi)->min(CarbonImmutable::now());
        $riwayat->save();
    }

    /**
     * Lima langkah pengiriman untuk halaman lacak.
     *
     * @param  array<string, mixed>|null  $keadaan
     * @return list<array{kunci: string, judul: string, keterangan: string|null, selesai: bool, waktu: string|null}>
     */
    private function linimasa(Pesanan $pesanan, ?PengirimanSimulasi $simulasi, ?array $keadaan): array
    {
        $dikemas = $pesanan->riwayatStatus->firstWhere('status_ke', StatusPesanan::Diproses->value);
        $sudahDikemas = in_array($pesanan->status, [
            StatusPesanan::Diproses->value, StatusPesanan::Dikirim->value, StatusPesanan::Selesai->value,
        ], true);

        $indeks = $keadaan ? array_search($keadaan['status'], PengirimanSimulasi::URUTAN_STATUS, true) : 0;
        $langkah = fn (string $status) => $indeks >= array_search($status, PengirimanSimulasi::URUTAN_STATUS, true);
        $waktu = fn (float $fraksi) => $simulasi ? $this->waktuTahap($simulasi, $fraksi)->toISOString() : null;

        return [
            [
                'kunci' => 'dikemas',
                'judul' => 'Pesanan dikemas',
                'keterangan' => 'Penjual menyiapkan paket',
                'selesai' => $sudahDikemas,
                'waktu' => $dikemas?->created_at?->toISOString(),
            ],
            [
                'kunci' => 'diambil',
                'judul' => 'Kurir mengambil paket',
                'keterangan' => $simulasi ? "{$simulasi->kurir->nama} di ".config('pengiriman.toko.nama') : null,
                'selesai' => $simulasi !== null && $langkah(PengirimanSimulasi::STATUS_DIAMBIL),
                'waktu' => $simulasi ? $waktu(0.0) : null,
            ],
            [
                'kunci' => 'perjalanan',
                'judul' => 'Paket dalam perjalanan',
                'keterangan' => null,
                'selesai' => $simulasi !== null && $langkah(PengirimanSimulasi::STATUS_PERJALANAN),
                'waktu' => $simulasi && $langkah(PengirimanSimulasi::STATUS_PERJALANAN) ? $waktu($this->ambangDiambil()) : null,
            ],
            [
                'kunci' => 'hampir_sampai',
                'judul' => 'Kurir hampir sampai',
                'keterangan' => null,
                'selesai' => $simulasi !== null && $langkah(PengirimanSimulasi::STATUS_HAMPIR_SAMPAI),
                'waktu' => $simulasi && $langkah(PengirimanSimulasi::STATUS_HAMPIR_SAMPAI)
                    ? $waktu($this->ambangHampirSampai($simulasi->jarak_meter))
                    : null,
            ],
            [
                'kunci' => 'diterima',
                'judul' => 'Pesanan berhasil diterima',
                'keterangan' => match (true) {
                    $pesanan->status === StatusPesanan::Selesai->value => 'Dikonfirmasi oleh pembeli',
                    $simulasi !== null && $langkah(PengirimanSimulasi::STATUS_TIBA) => 'Paket tiba. Tekan "Pesanan Diterima" untuk menyelesaikan.',
                    default => null,
                },
                'selesai' => $simulasi !== null && $langkah(PengirimanSimulasi::STATUS_TIBA),
                'waktu' => $simulasi && $langkah(PengirimanSimulasi::STATUS_TIBA) ? $waktu(1.0) : null,
            ],
        ];
    }

    /**
     * Koordinat tujuan: titik dari peta bila ada; bila tidak, dicari dari alamat
     * lalu dari nama kota. Null bila semuanya gagal (halaman lacak tanpa peta).
     *
     * @return array{0: float, 1: float}|null
     */
    private function tentukanTujuan(Pesanan $pesanan): ?array
    {
        if ($pesanan->lat_penerima !== null && $pesanan->lng_penerima !== null) {
            return [$pesanan->lat_penerima, $pesanan->lng_penerima];
        }

        $kota = (string) $pesanan->kota_tujuan;

        return $this->servisPeta->cariKoordinat(trim($pesanan->alamat_penerima.', '.$kota, ', '))
            ?? ($kota !== '' ? $this->servisPeta->cariKoordinat($kota) : null);
    }
}
