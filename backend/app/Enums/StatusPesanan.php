<?php

namespace App\Enums;

enum StatusPesanan: string
{
    case MenungguPembayaran = 'menunggu_pembayaran';
    case MenungguKonfirmasi = 'menunggu_konfirmasi';
    case Dibayar = 'dibayar';
    case Diproses = 'diproses';
    case Dikirim = 'dikirim';
    case Selesai = 'selesai';
    case Dibatalkan = 'dibatalkan';

    /**
     * Memeriksa apakah perpindahan dari status saat ini ke status tujuan sah.
     */
    public function bolehPindahKe(StatusPesanan $tujuan): bool
    {
        return in_array($tujuan, $this->berikutnya(), true);
    }

    /**
     * Status berikutnya yang boleh dipilih orang (penjual atau pembeli).
     * Dibayar tidak termasuk: hanya notifikasi terverifikasi dari payment
     * gateway yang dapat menetapkannya.
     *
     * @return StatusPesanan[]
     */
    public function berikutnyaManual(): array
    {
        return array_values(array_filter(
            $this->berikutnya(),
            fn (StatusPesanan $status) => $status !== self::Dibayar
        ));
    }

    /**
     * Mengembalikan daftar status berikutnya yang sah.
     *
     * @return StatusPesanan[]
     */
    public function berikutnya(): array
    {
        return match ($this) {
            self::MenungguPembayaran => [self::Dibayar, self::Dibatalkan],
            // Status lama (alur bukti transfer); pesanan lama hanya bisa dibatalkan.
            self::MenungguKonfirmasi => [self::Dibatalkan],
            self::Dibayar => [self::Diproses],
            self::Diproses => [self::Dikirim],
            self::Dikirim => [self::Selesai],
            self::Selesai, self::Dibatalkan => [],
        };
    }
}
