import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../enums/keadaan_muat.dart';
import '../exceptions/galat_api.dart';
import '../models/rincian_pesanan.dart';
import '../providers/penyedia_antrean.dart';
import '../providers/penyedia_pesanan.dart';
import '../widgets/gambar_bukti.dart';
import '../widgets/kartu_transfer.dart';
import '../widgets/pemilih_bukti.dart';
import '../widgets/tampilan_galat.dart';
import '../theme/zenvora_warna.dart';
import 'invoice_page.dart';

class RincianPesananPage extends StatefulWidget {
  final int idPesanan;
  // Dapat diganti di widget test (kamera/galeri tidak tersedia di tes)
  final PengambilGambar ambilGambar;

  const RincianPesananPage({
    super.key,
    required this.idPesanan,
    this.ambilGambar = ambilGambarBawaan,
  });

  @override
  State<RincianPesananPage> createState() => _RincianPesananPageState();
}

class _RincianPesananPageState extends State<RincianPesananPage> {
  KeadaanMuat _keadaan = KeadaanMuat.memuat;
  GalatApi? _galat;
  RincianPesanan? _pesanan;
  bool _sedangMengonfirmasi = false;
  bool _sedangMengubah = false;

  late final PenyediaAntrean _antrean;
  late final PenyediaPesanan _penyediaPesanan;
  bool _tadiTertunda = false;

  @override
  void initState() {
    super.initState();
    _antrean = context.read<PenyediaAntrean>();
    _penyediaPesanan = context.read<PenyediaPesanan>();
    _tadiTertunda = _antrean.menungguKonfirmasi(widget.idPesanan);
    _antrean.addListener(_saatAntreanBerubah);
    _penyediaPesanan.pesananDiperbarui.addListener(_saatServerMemberiTahu);
    _muatRincian();
  }

  @override
  void dispose() {
    _antrean.removeListener(_saatAntreanBerubah);
    _penyediaPesanan.pesananDiperbarui.removeListener(_saatServerMemberiTahu);
    super.dispose();
  }

  // Notifikasi push tiba saat halaman ini terbuka (mis. penjual baru saja
  // memverifikasi pembayaran): tampilkan status terbarunya tanpa tarik-segarkan.
  void _saatServerMemberiTahu() {
    final id = _penyediaPesanan.pesananDiperbarui.value.id;
    if (id == null || id == widget.idPesanan) _muatRincian();
  }

  // Muat ulang rincian saat konfirmasi tertunda akhirnya diproses
  void _saatAntreanBerubah() {
    final tertunda = _antrean.menungguKonfirmasi(widget.idPesanan);
    if (tertunda == _tadiTertunda) return;
    setState(() => _tadiTertunda = tertunda);
    if (!tertunda && !_sedangMengonfirmasi) {
      context.read<PenyediaPesanan>().hapusCache(widget.idPesanan);
      _muatRincian();
    }
  }

  Future<void> _muatRincian() async {
    setState(() {
      _keadaan = KeadaanMuat.memuat;
      _galat = null;
    });

    try {
      final p = await context.read<PenyediaPesanan>().rincian(widget.idPesanan);
      if (mounted) {
        setState(() {
          _pesanan = p;
          _keadaan = KeadaanMuat.berhasil;
        });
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

  Future<void> _konfirmasiPembayaran() async {
    if (_pesanan == null || _sedangMengonfirmasi) {
      return;
    }

    setState(() => _sedangMengonfirmasi = true);

    try {
      final pesanan = await _antrean.konfirmasiBayar(_pesanan!.id);
      if (mounted) {
        setState(() {
          if (pesanan != null) _pesanan = pesanan;
          _sedangMengonfirmasi = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(pesanan != null
                  ? 'Konfirmasi pembayaran terkirim ke penjual.'
                  : 'Konfirmasi disimpan dan dikirim otomatis saat online.')),
        );
      }
    } on GalatApi catch (e) {
      if (mounted) {
        setState(() => _sedangMengonfirmasi = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.pesan)),
        );
      }
    }
  }

  // Transfer manual: foto bukti -> antrean (kunci idempoten) -> server
  Future<void> _unggahBukti() async {
    if (_pesanan == null || _sedangMengonfirmasi) return;

    final bukti = await pilihBuktiTransfer(context, ambil: widget.ambilGambar);
    if (bukti == null || !mounted) return;

    setState(() => _sedangMengonfirmasi = true);
    try {
      final pesanan =
          await _antrean.kirimBukti(_pesanan!.id, bukti.isi, bukti.namaFile);
      if (!mounted) return;
      context.read<PenyediaPesanan>().hapusCache(_pesanan!.id);
      setState(() {
        if (pesanan != null) _pesanan = pesanan;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(pesanan != null
              ? 'Bukti transfer terkirim. Menunggu verifikasi penjual.'
              : 'Bukti disimpan dan dikirim otomatis saat online.')));
    } on GalatApi catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.pesan)));
      }
    } finally {
      if (mounted) setState(() => _sedangMengonfirmasi = false);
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
      backgroundColor: ZWarna.hitam,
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

    return RefreshIndicator(
      onRefresh: () async {
        context.read<PenyediaPesanan>().hapusCache(widget.idPesanan);
        await _muatRincian();
      },
      color: ZWarna.oranye,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ZWarna.permukaan,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: ZWarna.batas),
              ),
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
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: ZWarna.putih,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          p.dibuatPada,
                          style: const TextStyle(
                              fontSize: 12, color: ZWarna.teksSekunder),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: _warnaStatus(p.status).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      _labelStatus(p.status),
                      style: TextStyle(
                        color: _warnaStatus(p.status),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ZWarna.permukaan,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: ZWarna.batas),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Informasi Pengiriman',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(p.namaPenerima,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(p.alamatPenerima,
                      style: const TextStyle(
                          fontSize: 13, color: ZWarna.teksSamar)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.local_shipping_outlined,
                          size: 16, color: ZWarna.oranye),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Kurir: ${p.kurir?['nama'] ?? '-'} (${p.totalBeratGram} gram)',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                  if (p.nomorResi != null && p.nomorResi!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.qr_code_2,
                            size: 16, color: ZWarna.info),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Nomor resi: ${p.nomorResi}',
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: ZWarna.info),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ZWarna.permukaan,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: ZWarna.batas),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Produk Dipesan & Nomor Seri Unit',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  ...p.item.map((item) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: ZWarna.permukaanTinggi,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: ZWarna.batas),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: SizedBox(
                                  width: 48,
                                  height: 48,
                                  child: item.gambarUrl != null &&
                                          item.gambarUrl!.isNotEmpty
                                      ? Image.network(
                                          item.gambarUrl!,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              const ColoredBox(
                                            color: ZWarna.permukaan,
                                            child: Icon(Icons.devices_other,
                                                color: ZWarna.teksSamar),
                                          ),
                                        )
                                      : const ColoredBox(
                                          color: ZWarna.permukaan,
                                          child: Icon(Icons.devices_other,
                                              color: ZWarna.teksSamar),
                                        ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.namaProduk,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      _formatRupiah(item.subtotalItem),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: ZWarna.oranye,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${item.jumlah}x @ ${_formatRupiah(item.hargaSatuan)} • Garansi ${item.garansiBulan} bln • ${item.beratGramSatuan}g',
                            style: const TextStyle(
                                fontSize: 11, color: ZWarna.teksSekunder),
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
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: ZWarna.permukaan,
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(color: ZWarna.batas),
                                      ),
                                      child: Text(
                                        seri,
                                        style: const TextStyle(
                                          fontFamily: 'monospace',
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: ZWarna.oranye,
                                        ),
                                      ),
                                    );
                                  }).toList()
                                : [
                                    const Text(
                                      'Unit dialokasikan otomatis saat pesanan dibuat.',
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: ZWarna.teksSamar),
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
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ZWarna.permukaan,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: ZWarna.batas),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Rincian Pembayaran',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  _baris('Subtotal Produk', _formatRupiah(p.subtotal)),
                  const SizedBox(height: 4),
                  _baris('Ongkos Kirim', _formatRupiah(p.ongkir)),
                  const Divider(height: 16, color: ZWarna.batas),
                  _baris('Total Akhir', _formatRupiah(p.total),
                      tebal: true, warna: ZWarna.oranye),
                  const SizedBox(height: 4),
                  _baris('Metode', p.namaMetode),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _bukaInvoice,
                icon: const Icon(Icons.receipt_long_outlined),
                label: const Text('Lihat Invoice'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: ZWarna.putih,
                  side: const BorderSide(color: ZWarna.batas),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (p.pakaiTransfer && p.adaBuktiBayar) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: ZWarna.permukaan,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: ZWarna.batas),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Bukti Transfer',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(
                      p.status == 'menunggu_konfirmasi'
                          ? 'Sedang diverifikasi penjual.'
                          : 'Pembayaran sudah diverifikasi penjual.',
                      style: const TextStyle(
                          fontSize: 12, color: ZWarna.teksSekunder),
                    ),
                    const SizedBox(height: 10),
                    GambarBukti(idPesanan: p.id),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (p.status == 'menunggu_pembayaran' && p.pakaiTransfer) ...[
              KartuTransfer(pesanan: p),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed:
                      _sedangMengonfirmasi || _tadiTertunda || _sedangMengubah
                          ? null
                          : _unggahBukti,
                  icon: _sedangMengonfirmasi
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: ZWarna.hitam),
                        )
                      : const Icon(Icons.upload_file_outlined),
                  label: Text(_sedangMengonfirmasi
                      ? 'Mengirim Bukti...'
                      : _tadiTertunda
                          ? 'Menunggu Koneksi'
                          : 'Unggah Bukti Transfer'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ZWarna.oranye,
                    foregroundColor: ZWarna.hitam,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (p.status == 'menunggu_pembayaran' && !p.pakaiTransfer) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed:
                      _sedangMengonfirmasi || _tadiTertunda || _sedangMengubah
                          ? null
                          : _konfirmasiPembayaran,
                  icon: _sedangMengonfirmasi
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: ZWarna.hitam),
                        )
                      : const Icon(Icons.payments_outlined),
                  label: Text(_sedangMengonfirmasi
                      ? 'Mengirim Konfirmasi...'
                      : _tadiTertunda
                          ? 'Menunggu Koneksi'
                          : 'Saya Sudah Bayar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ZWarna.oranye,
                    foregroundColor: ZWarna.hitam,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (p.status == 'menunggu_pembayaran') ...[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  // Dikunci selama konfirmasi bayar masih di antrean, agar
                  // pesanan tidak dibatalkan lalu "dibayar" saat online.
                  onPressed:
                      _sedangMengonfirmasi || _tadiTertunda || _sedangMengubah
                          ? null
                          : _batalkanPesanan,
                  icon: const Icon(Icons.cancel_outlined),
                  label: const Text('Batalkan Pesanan'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ZWarna.galat,
                    side: const BorderSide(color: ZWarna.galat),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
              const SizedBox(height: 14),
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
                              strokeWidth: 2, color: ZWarna.hitam),
                        )
                      : const Icon(Icons.inventory_2_outlined),
                  label: const Text('Pesanan Diterima'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ZWarna.oranye,
                    foregroundColor: ZWarna.hitam,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ZWarna.permukaan,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: ZWarna.batas),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, size: 16, color: ZWarna.oranye),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Pembeli dapat mengonfirmasi pembayaran (transfer: unggah bukti), '
                      'membatalkan pesanan yang belum dibayar, dan menandai pesanan '
                      'diterima. Status '
                      'pengemasan dan pengiriman diperbarui penjual melalui panel admin web.',
                      style:
                          TextStyle(fontSize: 11.5, color: ZWarna.teksSekunder),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _baris(String label, String nilai,
      {bool tebal = false, Color? warna}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 13,
                color: ZWarna.teksSekunder,
                fontWeight: tebal ? FontWeight.bold : FontWeight.normal)),
        Text(nilai,
            style: TextStyle(
                fontSize: 13,
                fontWeight: tebal ? FontWeight.bold : FontWeight.w600,
                color: warna ?? ZWarna.putih)),
      ],
    );
  }
}
