import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../enums/keadaan_muat.dart';
import '../exceptions/galat_api.dart';
import '../models/rincian_pesanan.dart';
import '../providers/penyedia_pesanan.dart';
import '../services/pembuat_invoice.dart' show formatTanggal;
import '../widgets/gambar_produk.dart';
import '../widgets/linimasa_status.dart';
import '../widgets/tampilan_galat.dart';
import '../services/pembuka_tautan.dart';
import '../theme/zenvora_warna.dart';
import 'invoice_page.dart';
import 'lacak_pesanan_page.dart';

class RincianPesananPage extends StatefulWidget {
  final int idPesanan;
  // Dapat diganti di widget test (plugin url_launcher tidak tersedia di tes)
  final PembukaTautan bukaTautan;
  // true setelah checkout: halaman bayar langsung dibuka
  final bool bayarLangsung;

  const RincianPesananPage({
    super.key,
    required this.idPesanan,
    this.bukaTautan = bukaTautanBawaan,
    this.bayarLangsung = false,
  });

  @override
  State<RincianPesananPage> createState() => _RincianPesananPageState();
}

class _RincianPesananPageState extends State<RincianPesananPage>
    with WidgetsBindingObserver {
  KeadaanMuat _keadaan = KeadaanMuat.memuat;
  GalatApi? _galat;
  RincianPesanan? _pesanan;
  bool _sedangMembayar = false;
  bool _sedangMengubah = false;
  bool _sudahMembukaBayar = false;

  // Konfirmasi Midtrans biasanya tiba beberapa detik setelah pembeli kembali
  // dari browser, jadi status dibaca ulang berkala selama waktu itu.
  static const _jedaPantauBayar = Duration(seconds: 3);
  static const _batasPantauBayar = 40; // 40 x 3 detik = 2 menit
  Timer? _pemantauBayar;
  int _sisaPantauBayar = 0;

  late final PenyediaPesanan _penyediaPesanan;

  @override
  void initState() {
    super.initState();
    _penyediaPesanan = context.read<PenyediaPesanan>();
    _penyediaPesanan.pesananDiperbarui.addListener(_saatServerMemberiTahu);
    WidgetsBinding.instance.addObserver(this);
    _muatRincian().then((_) {
      if (mounted &&
          widget.bayarLangsung &&
          _pesanan?.status == 'menunggu_pembayaran') {
        _bayar();
      }
    });
  }

  @override
  void dispose() {
    _hentikanPantauBayar();
    WidgetsBinding.instance.removeObserver(this);
    _penyediaPesanan.pesananDiperbarui.removeListener(_saatServerMemberiTahu);
    super.dispose();
  }

  // Notifikasi push tiba saat halaman ini terbuka (mis. penjual baru saja
  // memverifikasi pembayaran): tampilkan status terbarunya tanpa tarik-segarkan.
  void _saatServerMemberiTahu() {
    final id = _penyediaPesanan.pesananDiperbarui.value.id;
    if (id == null || id == widget.idPesanan) _muatRincian();
  }

  Future<void> _muatRincian() async {
    setState(() {
      _keadaan = KeadaanMuat.memuat;
      _galat = null;
    });

    try {
      final statusLama = _pesanan?.status;
      final p = await context.read<PenyediaPesanan>().rincian(widget.idPesanan);
      if (mounted) {
        setState(() {
          _pesanan = p;
          _keadaan = KeadaanMuat.berhasil;
        });
        _kabarkanHasilBayar(statusLama, p);
      }
    } on GalatApi catch (e) {
      if (mounted) {
        setState(() {
          _galat = e;
          _keadaan = KeadaanMuat.galat;
        });
      }
    }
  }

  String _formatRupiah(num nominal) {
    final format =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);
    return format.format(nominal);
  }

  // Membuka halaman bayar Midtrans. Status tidak pernah ditandai di perangkat:
  // hanya server (lewat notifikasi Midtrans) yang menetapkan "dibayar".
  Future<void> _bayar() async {
    if (_pesanan == null || _sedangMembayar) return;
    setState(() => _sedangMembayar = true);

    String? galat;
    try {
      final alamat = Uri.tryParse(
          await context.read<PenyediaPesanan>().tautanBayar(_pesanan!.id));
      if (!mounted) return;
      if (alamat == null || !alamat.isScheme('https')) {
        galat = 'Alamat pembayaran tidak valid.';
      } else if (await widget.bukaTautan(alamat)) {
        _sudahMembukaBayar = true;
        _mulaiPantauBayar();
      } else {
        galat = 'Tidak dapat membuka halaman pembayaran.';
      }
    } on SambunganGagalException {
      galat = 'Butuh koneksi internet. Coba lagi saat online.';
    } on BatasWaktuException {
      galat = 'Server tidak membalas. Coba lagi.';
    } on ServerException {
      galat = 'Layanan pembayaran sedang tidak tersedia. Coba lagi nanti.';
    } on GalatApi catch (e) {
      galat = e.pesan;
      // Mis. status sudah berubah di server: tampilkan yang terbaru
      await _muatUlangDiam();
    }

    if (!mounted) return;
    setState(() => _sedangMembayar = false);
    if (galat != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(galat)));
    }
  }

  // Membaca ulang status dari server tanpa mengganti layar dengan indikator
  Future<void> _muatUlangDiam() async {
    final penyedia = context.read<PenyediaPesanan>();
    penyedia.hapusCache(widget.idPesanan);
    try {
      final statusLama = _pesanan?.status;
      final p = await penyedia.rincian(widget.idPesanan);
      if (mounted) {
        setState(() => _pesanan = p);
        _kabarkanHasilBayar(statusLama, p);
      }
    } on GalatApi catch (_) {
      // status lama tetap ditampilkan
    }
  }

  void _mulaiPantauBayar() {
    _hentikanPantauBayar();
    _sisaPantauBayar = _batasPantauBayar;
    _pemantauBayar = Timer.periodic(_jedaPantauBayar, (_) {
      if (!mounted ||
          _pesanan?.status != 'menunggu_pembayaran' ||
          _sisaPantauBayar-- <= 0) {
        _hentikanPantauBayar();
        return;
      }
      _muatUlangDiam();
    });
  }

  void _hentikanPantauBayar() {
    _pemantauBayar?.cancel();
    _pemantauBayar = null;
  }

  // Status berpindah dari menunggu pembayaran: beri tahu pembeli hasilnya.
  void _kabarkanHasilBayar(String? statusLama, RincianPesanan baru) {
    if (statusLama != 'menunggu_pembayaran' || baru.status == statusLama) {
      return;
    }
    _hentikanPantauBayar();

    if (!baru.lunas) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Pembayaran tidak selesai, pesanan dibatalkan.'),
      ));
      return;
    }

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.check_circle, color: ZWarna.sukses, size: 48),
        title: const Text('Pembayaran Berhasil'),
        content: Text(
          'Pembayaran ${baru.nomorPesanan} sudah diterima. '
          'Penjual akan segera mengemas pesanan Anda.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // Pembeli kembali dari browser setelah membayar; selama aplikasi di latar
  // belakang pemantauan dihentikan agar tidak membebani baterai dan server.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_sudahMembukaBayar || _pesanan?.status != 'menunggu_pembayaran') {
      return;
    }
    if (state == AppLifecycleState.resumed) {
      _muatUlangDiam();
      _mulaiPantauBayar();
    } else if (state == AppLifecycleState.paused) {
      _hentikanPantauBayar();
    }
  }

  void _bukaInvoice() {
    final p = _pesanan;
    if (p == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => InvoicePage(pesanan: p)),
    );
  }

  Future<void> _bukaLacak() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LacakPesananPage(idPesanan: widget.idPesanan),
      ),
    );
    // Status bisa berubah selama halaman lacak terbuka
    if (mounted) _muatUlangDiam();
  }

  Future<void> _ubahStatus({
    required String status,
    required String judul,
    required String pesan,
    required String teksYa,
    required String teksBerhasil,
  }) async {
    if (_pesanan == null || _sedangMengubah) return;

    final setuju = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(judul),
        content: Text(pesan),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Kembali'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(teksYa),
          ),
        ],
      ),
    );
    if (setuju != true || !mounted) return;

    setState(() => _sedangMengubah = true);
    try {
      final p = await context
          .read<PenyediaPesanan>()
          .ubahStatus(_pesanan!.id, status);
      if (!mounted) return;
      setState(() => _pesanan = p);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(teksBerhasil)));
    } on GalatApi catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.bisaDicobaLagi
              ? 'Butuh koneksi internet. Coba lagi saat online.'
              : e.pesan)));
    } finally {
      if (mounted) setState(() => _sedangMengubah = false);
    }
  }

  void _batalkanPesanan() => _ubahStatus(
        status: 'dibatalkan',
        judul: 'Batalkan pesanan?',
        pesan: 'Pesanan ${_pesanan!.nomorPesanan} akan dibatalkan dan '
            'stoknya dikembalikan. Tindakan ini tidak dapat diurungkan.',
        teksYa: 'Ya, Batalkan',
        teksBerhasil: 'Pesanan dibatalkan.',
      );

  void _tandaiDiterima() => _ubahStatus(
        status: 'selesai',
        judul: 'Pesanan sudah diterima?',
        pesan: 'Pastikan barang sudah sampai dan sesuai. '
            'Pesanan akan ditandai selesai.',
        teksYa: 'Ya, Sudah Diterima',
        teksBerhasil: 'Terima kasih! Pesanan ditandai selesai.',
      );

  String _labelStatus(String status) {
    switch (status) {
      case 'menunggu_pembayaran':
        return 'Menunggu Pembayaran';
      case 'menunggu_konfirmasi':
        return 'Menunggu Konfirmasi';
      case 'dibayar':
        return 'Dibayar';
      case 'diproses':
        return 'Diproses';
      case 'dikirim':
        return 'Dikirim';
      case 'selesai':
        return 'Selesai';
      case 'dibatalkan':
        return 'Dibatalkan';
      default:
        return status;
    }
  }

  Color _warnaStatus(String status) {
    switch (status) {
      case 'menunggu_pembayaran':
        return ZWarna.peringatan;
      case 'menunggu_konfirmasi':
        return ZWarna.peringatan;
      case 'dibayar':
        return ZWarna.info;
      case 'diproses':
        return ZWarna.info;
      case 'dikirim':
        return ZWarna.info;
      case 'selesai':
        return ZWarna.sukses;
      case 'dibatalkan':
        return ZWarna.galat;
      default:
        return ZWarna.teksSekunder;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ZWarna.latar,
      appBar: AppBar(
        title: const Text('Rincian Pesanan'),
        actions: [
          if (_pesanan != null)
            IconButton(
              icon: const Icon(Icons.receipt_long_outlined),
              tooltip: 'Lihat Invoice',
              onPressed: _bukaInvoice,
            ),
          IconButton(
            icon: const Icon(Icons.home_outlined),
            tooltip: 'Kembali ke Katalog',
            onPressed: () {
              Navigator.popUntil(context, (route) => route.isFirst);
            },
          ),
        ],
      ),
      body: _bangunBadan(),
    );
  }

  Widget _kartu({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: ZWarna.permukaan,
        borderRadius: BorderRadius.circular(ZRadius.besar),
        border: Border.all(color: ZWarna.batas),
        boxShadow: ZBayangan.halus,
      ),
      child: child,
    );
  }

  Widget _bangunBadan() {
    if (_keadaan == KeadaanMuat.memuat) {
      return const Center(
          child: CircularProgressIndicator(color: ZWarna.oranye));
    }

    if (_keadaan == KeadaanMuat.galat) {
      return TampilanGalat(
        galat: _galat ?? ServerException('Gagal memuat rincian pesanan'),
        saatCobaLagi: _muatRincian,
      );
    }

    final p = _pesanan!;
    final warnaStatus = _warnaStatus(p.status);

    return RefreshIndicator(
      onRefresh: () async {
        context.read<PenyediaPesanan>().hapusCache(widget.idPesanan);
        await _muatRincian();
      },
      color: ZWarna.oranye,
      backgroundColor: ZWarna.permukaan,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _kartu(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.nomorPesanan,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                                color: ZWarna.hitam,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              formatTanggal(p.dibuatPada),
                              style: const TextStyle(
                                fontSize: 12,
                                color: ZWarna.teksSamar,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: warnaStatus.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(ZRadius.penuh),
                        ),
                        child: Text(
                          _labelStatus(p.status),
                          style: TextStyle(
                            color: warnaStatus,
                            fontWeight: FontWeight.w700,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _kartu(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Informasi Pengiriman',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: ZWarna.hitam,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        p.namaPenerima,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: ZWarna.hitam,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        p.alamatPenerima,
                        style: const TextStyle(
                          fontSize: 13,
                          color: ZWarna.teksSekunder,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(Icons.local_shipping_outlined,
                              size: 16, color: ZWarna.oranye),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Kurir: ${p.kurir?['nama'] ?? '-'} (${p.totalBeratGram} gram)',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: ZWarna.charcoal,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (p.nomorResi != null && p.nomorResi!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.qr_code_2_rounded,
                                size: 16, color: ZWarna.info),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Nomor resi: ${p.nomorResi}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: ZWarna.info,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _kartu(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Produk Dipesan & Nomor Seri Unit',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: ZWarna.hitam,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...p.item.map((item) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: ZWarna.latar,
                            borderRadius: BorderRadius.circular(ZRadius.sedang),
                            border: Border.all(color: ZWarna.batas),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: SizedBox(
                                      width: 52,
                                      height: 52,
                                      child: GambarProduk(
                                        gambarUrl: item.gambarUrl,
                                        ukuranIkon: 24,
                                        warnaLatar: ZWarna.permukaanTinggi,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            item.namaProduk,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13.5,
                                              color: ZWarna.hitam,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          _formatRupiah(item.subtotalItem),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: ZWarna.oranye,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${item.jumlah}x @ ${_formatRupiah(item.hargaSatuan)} • Garansi ${item.garansiBulan} bln • ${item.beratGramSatuan}g',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: ZWarna.teksSamar,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Nomor Seri Fisik (IMEI / S/N Unit):',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: ZWarna.info,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: item.nomorSeri.isNotEmpty
                                    ? item.nomorSeri.map((seri) {
                                        return Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: ZWarna.oranyeLembut,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                            border: Border.all(
                                              color: ZWarna.oranye
                                                  .withValues(alpha: 0.25),
                                            ),
                                          ),
                                          child: Text(
                                            seri,
                                            style: const TextStyle(
                                              fontFamily: 'monospace',
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: ZWarna.oranyeGelap,
                                            ),
                                          ),
                                        );
                                      }).toList()
                                    : [
                                        const Text(
                                          'Unit dialokasikan otomatis saat pesanan dibuat.',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: ZWarna.teksSamar,
                                          ),
                                        ),
                                      ],
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _kartu(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Rincian Pembayaran',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: ZWarna.hitam,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _baris('Subtotal Produk', _formatRupiah(p.subtotal)),
                      const SizedBox(height: 6),
                      _baris('Ongkos Kirim', _formatRupiah(p.ongkir)),
                      const Divider(height: 20, color: ZWarna.batas),
                      _baris(
                        'Total Akhir',
                        _formatRupiah(p.total),
                        tebal: true,
                        warna: ZWarna.oranye,
                      ),
                      const SizedBox(height: 6),
                      _baris('Metode', p.namaMetode),
                    ],
                  ),
                ),
                if (p.riwayatStatus.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _kartu(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Lacak Pesanan',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: ZWarna.hitam,
                          ),
                        ),
                        const SizedBox(height: 14),
                        LinimasaStatus(riwayat: p.riwayatStatus),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _bukaInvoice,
                    icon: const Icon(Icons.receipt_long_outlined, size: 18),
                    label: const Text('Lihat Invoice'),
                    style: tombolSekunder(),
                  ),
                ),
                const SizedBox(height: 12),
                if (p.status == 'menunggu_pembayaran') ...[
                  if (_sudahMembukaBayar) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: ZWarna.peringatanLembut,
                        borderRadius: BorderRadius.circular(ZRadius.sedang),
                        border: Border.all(
                            color: ZWarna.peringatan.withValues(alpha: 0.3)),
                      ),
                      child: const Text(
                        'Menunggu konfirmasi pembayaran. Status diperbarui otomatis '
                        'setelah Midtrans mengonfirmasi; tarik ke bawah untuk '
                        'memeriksa lagi.',
                        key: Key('menunggu-konfirmasi-bayar'),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: ZWarna.peringatan,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      key: const Key('tombol-bayar'),
                      onPressed:
                          _sedangMembayar || _sedangMengubah ? null : _bayar,
                      icon: _sedangMembayar
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: ZWarna.putih),
                            )
                          : const Icon(Icons.payments_outlined, size: 18),
                      label: Text(_sedangMembayar
                          ? 'Membuka Pembayaran...'
                          : 'Bayar Sekarang'),
                      style: tombolUtama(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _sedangMembayar || _sedangMengubah
                          ? null
                          : _batalkanPesanan,
                      icon: const Icon(Icons.cancel_outlined, size: 18),
                      label: const Text('Batalkan Pesanan'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ZWarna.galat,
                        backgroundColor: ZWarna.permukaan,
                        side: const BorderSide(color: ZWarna.galat),
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(ZRadius.sedang + 2),
                        ),
                        textStyle: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                if (p.fotoBuktiUrl != null) ...[
                  _FotoBuktiSampai(url: p.fotoBuktiUrl!),
                  const SizedBox(height: 14),
                ],
                if (p.status == 'dikirim' || p.status == 'selesai') ...[
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const Key('tombol-lacak-kurir'),
                      onPressed: _bukaLacak,
                      icon: const Icon(Icons.two_wheeler_rounded, size: 18),
                      label: Text(p.status == 'dikirim'
                          ? 'Lacak Kurir'
                          : 'Lihat Riwayat Perjalanan'),
                      style: tombolSekunder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (p.status == 'dikirim') ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _sedangMengubah ? null : _tandaiDiterima,
                      icon: _sedangMengubah
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: ZWarna.putih),
                            )
                          : const Icon(Icons.inventory_2_outlined, size: 18),
                      label: const Text('Pesanan Diterima'),
                      style: tombolUtama(),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: ZWarna.permukaanTinggi,
                    borderRadius: BorderRadius.circular(ZRadius.sedang),
                    border: Border.all(color: ZWarna.batas),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline_rounded,
                          size: 16, color: ZWarna.oranye),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Pembayaran diproses Midtrans; status dibayar ditetapkan '
                          'otomatis setelah pembayaran terverifikasi. Pembeli dapat '
                          'membatalkan pesanan yang belum dibayar dan menandai pesanan '
                          'diterima. Status pengemasan dan pengiriman diperbarui '
                          'penjual melalui panel admin web.',
                          style: TextStyle(
                            fontSize: 12,
                            color: ZWarna.teksSekunder,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _baris(String label, String nilai,
      {bool tebal = false, Color? warna}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            color: tebal ? ZWarna.hitam : ZWarna.teksSekunder,
            fontWeight: tebal ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            nilai,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: tebal ? 15.5 : 13.5,
              fontWeight: tebal ? FontWeight.w700 : FontWeight.w600,
              color: warna ?? ZWarna.hitam,
            ),
          ),
        ),
      ],
    );
  }
}

// Foto bukti paket sampai dari penjual; ketuk untuk memperbesar.
class _FotoBuktiSampai extends StatelessWidget {
  final String url;

  const _FotoBuktiSampai({required this.url});

  Widget _gambar(BoxFit fit) => Image.network(
        url,
        fit: fit,
        errorBuilder: (_, __, ___) => const Center(
          child: Icon(Icons.broken_image_outlined,
              color: ZWarna.teksSamar, size: 40),
        ),
      );

  @override
  Widget build(BuildContext context) {
    // Gaya kartu disamakan dengan _kartu di halaman rincian (desain baru)
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: ZWarna.permukaan,
        borderRadius: BorderRadius.circular(ZRadius.besar),
        border: Border.all(color: ZWarna.batas),
        boxShadow: ZBayangan.halus,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Foto Bukti Paket Sampai',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: ZWarna.hitam,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Periksa foto dari penjual sebelum menekan Pesanan Diterima.',
            style: TextStyle(fontSize: 12, color: ZWarna.teksSekunder),
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () => showDialog(
              context: context,
              builder: (ctx) => Dialog(
                backgroundColor: Colors.black,
                insetPadding: const EdgeInsets.all(12),
                child: InteractiveViewer(child: _gambar(BoxFit.contain)),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(ZRadius.sedang),
              child: SizedBox(
                height: 200,
                width: double.infinity,
                child: ColoredBox(
                  color: ZWarna.permukaanTinggi,
                  child: _gambar(BoxFit.cover),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
