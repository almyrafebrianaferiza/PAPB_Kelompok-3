import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../models/rincian_pesanan.dart';
import '../services/pembuat_invoice.dart';
import '../theme/zenvora_warna.dart';

// Invoice / bukti pembayaran pesanan. Tampil di aplikasi dan bisa
// dibagikan atau dicetak sebagai PDF.
class InvoicePage extends StatefulWidget {
  final RincianPesanan pesanan;

  const InvoicePage({super.key, required this.pesanan});

  @override
  State<InvoicePage> createState() => _InvoicePageState();
}

class _InvoicePageState extends State<InvoicePage> {
  bool _sedangMembuat = false;

  Future<void> _bagikanPdf() async {
    if (_sedangMembuat) return;
    setState(() => _sedangMembuat = true);
    try {
      final pdf = await buatPdfInvoice(widget.pesanan);
      await Printing.sharePdf(
        bytes: pdf,
        filename: 'Invoice-${widget.pesanan.nomorPesanan}.pdf',
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal membuat PDF invoice.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sedangMembuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pesanan;
    final status = statusTagihan(p);
    final warnaStatus = switch (status) {
      StatusTagihan.lunas => ZWarna.sukses,
      StatusTagihan.dibatalkan => ZWarna.galat,
      _ => ZWarna.peringatan,
    };
    return Scaffold(
      backgroundColor: ZWarna.latar,
      appBar: AppBar(
        title: const Text('Invoice'),
        actions: [
          IconButton(
            tooltip: 'Bagikan PDF',
            onPressed: _sedangMembuat ? null : _bagikanPdf,
            icon: const Icon(Icons.share_outlined),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: ZWarna.permukaan,
                  borderRadius: BorderRadius.circular(ZRadius.ekstra),
                  border: Border.all(color: ZWarna.batas),
                  boxShadow: ZBayangan.halus,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ZENVORĀ',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: ZWarna.oranye,
                                  letterSpacing: 0.4,
                                ),
                              ),
                              Text(
                                'Toko Elektronik Online',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: ZWarna.teksSamar,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: warnaStatus.withValues(alpha: 0.12),
                            border: Border.all(
                                color: warnaStatus.withValues(alpha: 0.45)),
                            borderRadius: BorderRadius.circular(ZRadius.penuh),
                          ),
                          child: Text(
                            labelTagihan(status),
                            style: TextStyle(
                              color: warnaStatus,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'INVOICE',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: ZWarna.hitam,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _Info('Nomor', nomorInvoice(p)),
                    _Info('Tanggal', formatTanggal(p.dibuatPada)),
                    _Info('Pesanan', p.nomorPesanan),
                    const Divider(height: 28, color: ZWarna.batas),
                    const _Judul('Ditagihkan kepada'),
                    Text(
                      p.namaPenerima,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: ZWarna.hitam,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      p.alamatPenerima,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: ZWarna.teksSekunder,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const _Judul('Pembayaran'),
                    Text(
                      p.namaMetode,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: ZWarna.hitam,
                      ),
                    ),
                    const Divider(height: 28, color: ZWarna.batas),
                    const _Judul('Rincian'),
                    for (final i in p.item)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    i.namaProduk,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: ZWarna.hitam,
                                    ),
                                  ),
                                  Text(
                                    '${i.jumlah} x ${formatRupiah(i.hargaSatuan)}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: ZWarna.teksSamar,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              formatRupiah(i.subtotalItem),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: ZWarna.hitam,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const Divider(height: 24, color: ZWarna.batas),
                    _Total('Subtotal', formatRupiah(p.subtotal)),
                    _Total('Ongkos Kirim', formatRupiah(p.ongkir)),
                    const SizedBox(height: 6),
                    _Total('Total', formatRupiah(p.total), tebal: true),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _sedangMembuat ? null : _bagikanPdf,
                  icon: _sedangMembuat
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: ZWarna.putih),
                        )
                      : const Icon(Icons.picture_as_pdf_outlined, size: 19),
                  label: const Text('Bagikan / Simpan PDF'),
                  style: tombolUtama(),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _Judul extends StatelessWidget {
  final String teks;

  const _Judul(this.teks);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          teks.toUpperCase(),
          style: const TextStyle(
            fontSize: 10.5,
            letterSpacing: 0.7,
            fontWeight: FontWeight.w700,
            color: ZWarna.teksSamar,
          ),
        ),
      );
}

class _Info extends StatelessWidget {
  final String label;
  final String nilai;

  const _Info(this.label, this.nilai);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            SizedBox(
              width: 72,
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: ZWarna.teksSamar,
                ),
              ),
            ),
            Expanded(
              child: Text(
                nilai,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: ZWarna.hitam,
                ),
              ),
            ),
          ],
        ),
      );
}

class _Total extends StatelessWidget {
  final String label;
  final String nilai;
  final bool tebal;

  const _Total(this.label, this.nilai, {this.tebal = false});

  @override
  Widget build(BuildContext context) {
    final gaya = TextStyle(
      fontSize: tebal ? 17 : 13.5,
      fontWeight: tebal ? FontWeight.w700 : FontWeight.w500,
      color: tebal ? ZWarna.oranye : ZWarna.hitam,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: gaya.copyWith(
              color: tebal ? ZWarna.hitam : ZWarna.teksSekunder,
            ),
          ),
          Text(nilai, style: gaya),
        ],
      ),
    );
  }
}
