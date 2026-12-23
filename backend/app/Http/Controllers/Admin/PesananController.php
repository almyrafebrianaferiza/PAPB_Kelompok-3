<?php

namespace App\Http\Controllers\Admin;

use App\Enums\StatusPesanan;
use App\Exceptions\BentrokException;
use App\Http\Controllers\Controller;
use App\Models\Pesanan;
use App\Services\ServisNotifikasi;
use App\Services\ServisPesanan;
use App\Services\ServisSimulasiPengiriman;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\View\View;

class PesananController extends Controller
{
    public function __construct(
        protected ServisPesanan $servisPesanan,
        protected ServisNotifikasi $servisNotifikasi,
        protected ServisSimulasiPengiriman $servisSimulasi
    ) {}

    /**
     * Menampilkan daftar pesanan dengan filter status.
     */
    public function index(Request $request): View
    {
        $statusTerpilih = $request->query('status');
        $nilaiStatus = array_map(fn (StatusPesanan $status) => $status->value, StatusPesanan::cases());

        if (! in_array($statusTerpilih, $nilaiStatus, true)) {
            $statusTerpilih = null;
        }

        $pesanan = Pesanan::with(['pelanggan', 'kurir'])
            ->when($statusTerpilih, fn ($query) => $query->where('status', $statusTerpilih))
            ->orderByDesc('created_at')
            ->paginate(15)
            ->withQueryString();

        $hitunganStatus = Pesanan::query()
            ->selectRaw('status, COUNT(*) as jumlah')
            ->groupBy('status')
            ->pluck('jumlah', 'status');

        return view('admin.pesanan.index', [
            'judulHalaman' => 'Pesanan Masuk',
            'pesanan' => $pesanan,
            'statusTerpilih' => $statusTerpilih,
            'hitunganStatus' => $hitunganStatus,
            'totalSemua' => $hitunganStatus->sum(),
            'daftarStatus' => StatusPesanan::cases(),
        ]);
    }

    /**
     * Menampilkan rincian satu pesanan beserta unit serialnya.
     */
    public function show(Pesanan $pesanan): View
    {
        $pesanan->load(['pelanggan', 'kurir', 'metodePembayaran', 'detail.unit', 'pembayaran', 'riwayatStatus']);

        $statusSekarang = StatusPesanan::from($pesanan->status);

        // Peta hanya untuk pesanan yang sudah punya simulasi; halaman admin
        // tidak memulai simulasi baru.
        $lacak = $pesanan->pengirimanSimulasi()->exists()
            ? $this->servisSimulasi->rincianLacak($pesanan)
            : null;

        return view('admin.pesanan.show', [
            'judulHalaman' => 'Rincian Pesanan',
            'pesanan' => $pesanan,
            'statusBerikutnya' => $statusSekarang->berikutnyaManual(),
            'lacak' => $lacak,
        ]);
    }

    /**
     * Memproses perpindahan status pesanan melalui state machine resmi.
     */
    public function ubahStatus(Request $request, Pesanan $pesanan): RedirectResponse
    {
        $data = $request->validate([
            'status' => ['required', 'string'],
        ], [
            'status.required' => 'Status tujuan wajib dipilih.',
        ]);

        try {
            $pesananBaru = $this->servisPesanan->ubahStatus($pesanan->id, $data['status'], oleh: 'admin');
        } catch (BentrokException $exception) {
            return back()->withErrors(['status' => $exception->getMessage()]);
        }

        $this->servisNotifikasi->pesananBerubah($pesananBaru);

        return back()->with('status', "Status pesanan {$pesanan->nomor_pesanan} berhasil diperbarui.");
    }

    /**
     * Menambah update posisi paket ke linimasa pesanan yang sedang dikirim.
     */
    public function tambahPosisi(Request $request, Pesanan $pesanan): RedirectResponse
    {
        $data = $request->validate([
            'catatan' => ['required', 'string', 'max:150'],
        ], [
            'catatan.required' => 'Posisi paket wajib diisi.',
            'catatan.max' => 'Posisi paket maksimal 150 karakter.',
        ]);

        $catatan = trim($data['catatan']);

        try {
            $pesananBaru = $this->servisPesanan->tambahPosisiPaket($pesanan->id, $catatan);
        } catch (BentrokException $exception) {
            return back()->withErrors(['catatan' => $exception->getMessage()]);
        }

        $this->servisNotifikasi->posisiPaket($pesananBaru, $catatan);

        return back()->with('status', "Posisi paket {$pesanan->nomor_pesanan} diperbarui.");
    }

    /**
     * Mengunggah foto bukti paket sampai untuk pesanan yang sedang dikirim.
     */
    public function unggahFotoBukti(Request $request, Pesanan $pesanan): RedirectResponse
    {
        $data = $request->validate([
            'foto' => ['required', 'image', 'mimes:jpg,jpeg,png,webp', 'max:2048'],
        ], [
            'foto.required' => 'Foto bukti wajib dipilih.',
            'foto.image' => 'Berkas harus berupa gambar.',
            'foto.mimes' => 'Foto harus berformat jpg, jpeg, png, atau webp.',
            'foto.max' => 'Ukuran foto maksimal 2 MB.',
        ]);

        try {
            $pesananBaru = $this->servisPesanan->simpanFotoBuktiSampai($pesanan->id, $data['foto']);
        } catch (BentrokException $exception) {
            return back()->withErrors(['foto' => $exception->getMessage()]);
        }

        $this->servisNotifikasi->posisiPaket($pesananBaru, ServisPesanan::CATATAN_PAKET_SAMPAI);

        return back()->with('status', "Foto bukti paket {$pesanan->nomor_pesanan} tersimpan.");
    }

    /**
     * Menyimpan nomor resi lalu memajukan pesanan ke status dikirim.
     */
    public function simpanResi(Request $request, Pesanan $pesanan): RedirectResponse
    {
        $data = $request->validate([
            'nomor_resi' => ['required', 'string', 'max:50'],
        ], [
            'nomor_resi.required' => 'Nomor resi wajib diisi.',
            'nomor_resi.max' => 'Nomor resi maksimal 50 karakter.',
        ]);

        $statusSekarang = StatusPesanan::from($pesanan->status);

        if (! in_array($statusSekarang, [StatusPesanan::Diproses, StatusPesanan::Dikirim], true)) {
            return back()->withErrors([
                'nomor_resi' => 'Resi hanya dapat diisi saat pesanan berstatus diproses atau dikirim.',
            ]);
        }

        $pesanan->update(['nomor_resi' => $data['nomor_resi']]);

        try {
            if ($statusSekarang === StatusPesanan::Diproses) {
                $this->servisPesanan->ubahStatus($pesanan->id, StatusPesanan::Dikirim->value, oleh: 'admin');
            }
        } catch (BentrokException $exception) {
            return back()->withErrors(['nomor_resi' => $exception->getMessage()]);
        }

        // Resi baru (atau resi yang diperbarui) dikabarkan ke pembeli
        $this->servisNotifikasi->pesananBerubah($pesanan->fresh());

        return back()->with('status', "Resi {$data['nomor_resi']} tersimpan dan pesanan ditandai dikirim.");
    }
}
