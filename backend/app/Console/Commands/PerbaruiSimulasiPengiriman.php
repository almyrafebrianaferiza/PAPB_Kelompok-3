<?php

namespace App\Console\Commands;

use App\Enums\StatusPesanan;
use App\Models\PengirimanSimulasi;
use App\Services\ServisSimulasiPengiriman;
use Illuminate\Console\Attributes\Description;
use Illuminate\Console\Attributes\Signature;
use Illuminate\Console\Command;

/**
 * Memajukan simulasi yang belum tiba, termasuk pesanan yang tidak sedang
 * dibuka siapa pun, agar riwayat status tetap terisi tepat waktu.
 * Dijadwalkan tiap menit; berhenti sendiri karena simulasi tiba di 100%.
 */
#[Signature('simulasi:perbarui')]
#[Description('Memperbarui posisi dan tahap simulasi kurir yang sedang berjalan')]
class PerbaruiSimulasiPengiriman extends Command
{
    public function handle(ServisSimulasiPengiriman $servisSimulasi): int
    {
        $jumlah = 0;

        PengirimanSimulasi::query()
            ->where('status', '!=', PengirimanSimulasi::STATUS_TIBA)
            ->whereHas('pesanan', fn ($query) => $query->where('status', StatusPesanan::Dikirim->value))
            ->each(function (PengirimanSimulasi $simulasi) use ($servisSimulasi, &$jumlah) {
                $servisSimulasi->sinkronkan($simulasi);
                $jumlah++;
            });

        $this->info("{$jumlah} simulasi diperbarui.");

        return self::SUCCESS;
    }
}
