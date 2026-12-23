<?php

namespace App\Services;

use App\Enums\StatusPesanan;
use App\Exceptions\BentrokException;
use App\Exceptions\GerbangPembayaranException;
use App\Models\Pesanan;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Throwable;

class ServisPesanan
{
    public function __construct(
        protected ServisStok $servisStok,
        protected ServisMidtrans $servisMidtrans,
        protected ServisSimulasiPengiriman $servisSimulasi
    ) {}

    /**
     * Satu-satunya pihak yang boleh menetapkan status dibayar.
     */
    public const OLEH_GATEWAY = 'midtrans';

    public const CATATAN_PAKET_SAMPAI = 'Paket telah sampai di alamat tujuan. Foto bukti tersedia.';

    /**
     * $abaikanUlangan: bila true, permintaan ulang ke status yang sudah tercapai
     * dibalas dengan pesanan apa adanya (tanpa efek kedua), bukan 409.
     * $oleh: diisi OLEH_GATEWAY hanya oleh servis webhook; status dibayar
     * ditolak dari pemanggil lain (admin, pembeli, API). Nilai $oleh juga
     * dicatat di riwayat status.
     */
    public function ubahStatus(
        int $pesananId,
        string $statusBaruNilai,
        bool $abaikanUlangan = false,
        ?string $oleh = null
    ): Pesanan {
        if ($statusBaruNilai === StatusPesanan::Dibayar->value && $oleh !== self::OLEH_GATEWAY) {
            throw new BentrokException('Status dibayar hanya dapat ditetapkan oleh payment gateway');
        }

        $pesanan = DB::transaction(function () use ($pesananId, $statusBaruNilai, $abaikanUlangan, $oleh) {
            // Baris dikunci sebelum status diperiksa agar dua permintaan
            // bersamaan tidak sama-sama lolos.
            $pesanan = Pesanan::lockForUpdate()->findOrFail($pesananId);
            $statusSekarang = StatusPesanan::from($pesanan->status);
            $statusBaru = StatusPesanan::tryFrom($statusBaruNilai);

            if ($abaikanUlangan && $statusBaru === $statusSekarang) {
                return $pesanan->load('detail.unit', 'kurir', 'metodePembayaran');
            }

            if (! $statusBaru || ! $statusSekarang->bolehPindahKe($statusBaru)) {
                throw new BentrokException(
                    "Pesanan berstatus {$pesanan->status} tidak dapat dipindah ke {$statusBaruNilai}"
                );
            }

            $pesanan->update(['status' => $statusBaru->value]);
            $pesanan->riwayatStatus()->create([
                'status_dari' => $statusSekarang->value,
                'status_ke' => $statusBaru->value,
                'oleh' => $oleh ?? 'sistem',
            ]);

            // Jika pesanan dibatalkan, kembalikan unit fisik serial ke status 'tersedia' dan sinkronkan stok
            if ($statusBaru === StatusPesanan::Dibatalkan) {
                foreach ($pesanan->detail as $detail) {
                    $this->servisStok->kembalikanUnit($detail->id);
                }
            }

            return $pesanan->load('detail.unit', 'kurir', 'metodePembayaran');
        });

        // Pembatalan dari gateway sendiri tidak perlu dikirim balik ke gateway.
        if ($pesanan->status === StatusPesanan::Dibatalkan->value && $oleh !== self::OLEH_GATEWAY) {
            $this->batalkanTransaksiGateway($pesanan);
        }

        // Paket berangkat: mulai simulasi kurir. Kegagalan (mis. layanan peta
        // mati) hanya dicatat; perubahan status tetap berlaku.
        if ($pesanan->status === StatusPesanan::Dikirim->value) {
            try {
                $this->servisSimulasi->mulai($pesanan);
            } catch (Throwable $galat) {
                Log::warning('Simulasi pengiriman gagal dimulai: '.$galat->getMessage(), ['pesanan_id' => $pesanan->id]);
            }
        }

        return $pesanan;
    }

    /**
     * Menutup tagihan Midtrans pesanan yang dibatalkan agar tidak bisa dibayar.
     * Kegagalan hanya dicatat: pembatalan pesanan tetap berlaku.
     */
    /**
     * Mencatat posisi terbaru paket yang sedang dikirim (mis. "Paket tiba di hub
     * Surabaya"). Status tidak berubah; baris riwayat dikirim -> dikirim.
     *
     * @throws BentrokException bila pesanan tidak sedang dikirim
     */
    public function tambahPosisiPaket(int $pesananId, string $catatan): Pesanan
    {
        return DB::transaction(function () use ($pesananId, $catatan) {
            $pesanan = Pesanan::lockForUpdate()->findOrFail($pesananId);

            if ($pesanan->status !== StatusPesanan::Dikirim->value) {
                throw new BentrokException('Posisi paket hanya dapat diperbarui saat pesanan berstatus dikirim');
            }

            $pesanan->riwayatStatus()->create([
                'status_dari' => $pesanan->status,
                'status_ke' => $pesanan->status,
                'oleh' => 'admin',
                'catatan' => $catatan,
            ]);

            return $pesanan;
        });
    }

    /**
     * Menyimpan foto bukti paket sampai. Unggahan pertama juga dicatat di
     * linimasa; unggahan berikutnya hanya mengganti foto.
     *
     * @throws BentrokException bila pesanan tidak sedang dikirim
     */
    public function simpanFotoBuktiSampai(int $pesananId, UploadedFile $foto): Pesanan
    {
        $pathBaru = $foto->store('bukti-sampai', 'public');

        try {
            [$pesanan, $pathLama] = DB::transaction(function () use ($pesananId, $pathBaru) {
                $pesanan = Pesanan::lockForUpdate()->findOrFail($pesananId);

                if ($pesanan->status !== StatusPesanan::Dikirim->value) {
                    throw new BentrokException('Foto bukti hanya dapat diunggah saat pesanan berstatus dikirim');
                }

                $pathLama = $pesanan->foto_bukti_sampai;
                $pesanan->update(['foto_bukti_sampai' => $pathBaru]);

                if ($pathLama === null) {
                    $pesanan->riwayatStatus()->create([
                        'status_dari' => $pesanan->status,
                        'status_ke' => $pesanan->status,
                        'oleh' => 'admin',
                        'catatan' => self::CATATAN_PAKET_SAMPAI,
                    ]);
                }

                return [$pesanan, $pathLama];
            });
        } catch (Throwable $galat) {
            Storage::disk('public')->delete($pathBaru);

            throw $galat;
        }

        if ($pathLama !== null) {
            Storage::disk('public')->delete($pathLama);
        }

        return $pesanan;
    }

    public function batalkanTransaksiGateway(Pesanan $pesanan): void
    {
        $pembayaran = $pesanan->pembayaran()->first();

        if (! $pembayaran || $pembayaran->status !== 'pending') {
            return;
        }

        try {
            if ($this->servisMidtrans->batalkan($pembayaran->order_id)) {
                $pembayaran->update(['status' => 'cancel']);
            }
        } catch (GerbangPembayaranException $galat) {
            Log::warning('Pembatalan transaksi Midtrans gagal: '.$galat->getMessage(), ['pesanan_id' => $pesanan->id]);
        }
    }

    public function formatRincian(Pesanan $pesanan): array
    {
        $pesanan->loadMissing(['detail.produk', 'riwayatStatus', 'pembayaran']);

        $statusEnum = StatusPesanan::from($pesanan->status);
        $statusBerikutnya = array_map(fn ($s) => $s->value, $statusEnum->berikutnyaManual());

        $items = $pesanan->detail->map(function ($d) {
            return [
                'id' => $d->id,
                'produk_id' => $d->produk_id,
                'nama_produk' => $d->nama_produk,
                'gambar_url' => $d->produk?->gambar_url,
                'harga_satuan' => $d->harga_satuan,
                'jumlah' => $d->jumlah,
                'subtotal_item' => $d->subtotal_item,
                'berat_gram_satuan' => $d->berat_gram_satuan,
                'garansi_bulan' => $d->garansi_bulan,
                'nomor_seri' => $d->unit->pluck('nomor_seri')->values()->toArray(),
            ];
        });

        return [
            'id' => $pesanan->id,
            'nomor_pesanan' => $pesanan->nomor_pesanan,
            'status' => $pesanan->status,
            'status_berikutnya' => $statusBerikutnya,
            'nomor_resi' => $pesanan->nomor_resi,
            'foto_bukti_url' => $pesanan->foto_bukti_url,
            'nama_penerima' => $pesanan->nama_penerima,
            'alamat_penerima' => $pesanan->alamat_penerima,
            'kota_tujuan' => $pesanan->kota_tujuan,
            'zona_tujuan' => $pesanan->zona_tujuan,
            'lat_penerima' => $pesanan->lat_penerima,
            'lng_penerima' => $pesanan->lng_penerima,
            'kurir' => [
                'nama' => $pesanan->kurir?->nama,
                'wilayah' => $pesanan->kurir?->wilayah,
                'tarif_per_kg' => $pesanan->tarif_per_kg_saat_pesan,
            ],
            'metode_pembayaran' => [
                'kode' => $pesanan->metodePembayaran?->kode,
                'nama' => $pesanan->metodePembayaran?->nama,
            ],
            'subtotal' => $pesanan->subtotal,
            'total_berat_gram' => $pesanan->total_berat_gram,
            'berat_kg_tertagih' => $pesanan->berat_kg_tertagih,
            'ongkir' => $pesanan->ongkir,
            'total' => $pesanan->total,
            'item' => $items,
            'pembayaran' => $pesanan->pembayaran ? [
                'status' => $pesanan->pembayaran->status,
                'jenis' => $pesanan->pembayaran->jenis_pembayaran,
            ] : null,
            'riwayat_status' => $pesanan->riwayatStatus->map(fn ($riwayat) => [
                'status_dari' => $riwayat->status_dari,
                'status_ke' => $riwayat->status_ke,
                'oleh' => $riwayat->oleh,
                'catatan' => $riwayat->catatan,
                'waktu' => $riwayat->created_at->toISOString(),
            ])->values()->all(),
            'dibuat_pada' => $pesanan->created_at->toISOString(),
        ];
    }
}
