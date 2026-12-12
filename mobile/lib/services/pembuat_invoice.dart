import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/rincian_pesanan.dart';

// Data & PDF invoice. Dipisah dari layar agar bisa diuji tanpa UI dan
// dipakai bersama oleh tampilan invoice maupun file PDF yang dibagikan.

final _rupiah =
    NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);

String formatRupiah(num nominal) => _rupiah.format(nominal);

String nomorInvoice(RincianPesanan p) => 'INV/${p.nomorPesanan}';

enum StatusTagihan { lunas, menungguVerifikasi, belumDibayar, dibatalkan }

StatusTagihan statusTagihan(RincianPesanan p) {
  if (p.status == 'dibatalkan') return StatusTagihan.dibatalkan;
  if (p.lunas) return StatusTagihan.lunas;
  if (p.status == 'menunggu_konfirmasi') {
    return StatusTagihan.menungguVerifikasi;
  }
  return StatusTagihan.belumDibayar;
}

String labelTagihan(StatusTagihan s) => switch (s) {
      StatusTagihan.lunas => 'LUNAS',
      StatusTagihan.menungguVerifikasi => 'MENUNGGU VERIFIKASI',
      StatusTagihan.belumDibayar => 'BELUM DIBAYAR',
      StatusTagihan.dibatalkan => 'DIBATALKAN',
    };

const _bulan = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', //
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

// ISO-8601 dari server -> "12 Desember 2026, 15:04" (waktu perangkat)
String formatTanggal(String iso) {
  final t = DateTime.tryParse(iso)?.toLocal();
  if (t == null) return iso;
  final jam = '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}';
  return '${t.day} ${_bulan[t.month - 1]} ${t.year}, $jam';
}

Future<Uint8List> buatPdfInvoice(RincianPesanan p) async {
  final status = statusTagihan(p);
  final warnaStatus = switch (status) {
    StatusTagihan.lunas => PdfColors.green700,
    StatusTagihan.dibatalkan => PdfColors.red700,
    _ => PdfColors.orange800,
  };
  const oranye = PdfColor.fromInt(0xFFFF6A00);
  final rekening = p.rekeningTujuan;

  final dokumen = pw.Document(
    title: 'Invoice ${p.nomorPesanan}',
    author: 'Zenvora',
  );

  dokumen.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      build: (context) => [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('ZENVORA',
                    style: const pw.TextStyle(
                        fontSize: 22,
                        fontWeight: pw.FontWeight.bold,
                        color: oranye)),
                pw.Text('Toko Elektronik Online',
                    style: const pw.TextStyle(
                        fontSize: 9, color: PdfColors.grey700)),
              ],
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text('INVOICE',
                    style: const pw.TextStyle(
                        fontSize: 20, fontWeight: pw.FontWeight.bold)),
                pw.Text(nomorInvoice(p),
                    style: const pw.TextStyle(fontSize: 10)),
                pw.Text(formatTanggal(p.dibuatPada),
                    style: const pw.TextStyle(
                        fontSize: 9, color: PdfColors.grey700)),
                pw.SizedBox(height: 6),
                pw.Container(
                  padding:
                      const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: warnaStatus, width: 1.2),
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Text(labelTagihan(status),
                      style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                          color: warnaStatus)),
                ),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 18),
        pw.Divider(color: PdfColors.grey400),
        pw.SizedBox(height: 10),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: _blok('Ditagihkan kepada', [
                p.namaPenerima,
                p.alamatPenerima,
              ]),
            ),
            pw.SizedBox(width: 20),
            pw.Expanded(
              child: _blok('Pembayaran', [
                p.namaMetode,
                if (rekening != null)
                  '${rekening['bank']} ${rekening['nomor']} a.n. ${rekening['atas_nama']}',
                'Kurir: ${p.kurir?['nama'] ?? '-'}',
                'No. Pesanan: ${p.nomorPesanan}',
              ]),
            ),
          ],
        ),
        pw.SizedBox(height: 16),
        pw.TableHelper.fromTextArray(
          headers: ['Produk', 'Qty', 'Harga Satuan', 'Subtotal'],
          data: [
            for (final i in p.item)
              [
                i.namaProduk,
                '${i.jumlah}',
                formatRupiah(i.hargaSatuan),
                formatRupiah(i.subtotalItem),
              ],
          ],
          headerStyle: const pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white),
          headerDecoration: const pw.BoxDecoration(color: oranye),
          cellStyle: const pw.TextStyle(fontSize: 10),
          cellAlignments: {
            1: pw.Alignment.center,
            2: pw.Alignment.centerRight,
            3: pw.Alignment.centerRight,
          },
          columnWidths: {
            0: const pw.FlexColumnWidth(4),
            1: const pw.FlexColumnWidth(1),
            2: const pw.FlexColumnWidth(2.4),
            3: const pw.FlexColumnWidth(2.4),
          },
        ),
        pw.SizedBox(height: 12),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.SizedBox(
            width: 230,
            child: pw.Column(
              children: [
                _barisTotal('Subtotal', formatRupiah(p.subtotal)),
                _barisTotal('Ongkos Kirim', formatRupiah(p.ongkir)),
                pw.Divider(color: PdfColors.grey400),
                _barisTotal('Total', formatRupiah(p.total), tebal: true),
              ],
            ),
          ),
        ),
        pw.SizedBox(height: 28),
        pw.Text(
          status == StatusTagihan.lunas
              ? 'Pembayaran telah diterima. Terima kasih telah berbelanja di Zenvora.'
              : 'Invoice ini sah sebagai tagihan. Status akan berubah menjadi LUNAS '
                  'setelah pembayaran diverifikasi penjual.',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
        ),
      ],
    ),
  );

  return dokumen.save();
}

pw.Widget _blok(String judul, List<String> baris) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(judul.toUpperCase(),
            style: const pw.TextStyle(
                fontSize: 8,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.grey600)),
        pw.SizedBox(height: 4),
        for (final b in baris)
          pw.Text(b, style: const pw.TextStyle(fontSize: 10)),
      ],
    );

pw.Widget _barisTotal(String label, String nilai, {bool tebal = false}) =>
    pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label,
              style: pw.TextStyle(
                  fontSize: tebal ? 12 : 10,
                  fontWeight: tebal ? pw.FontWeight.bold : null)),
          pw.Text(nilai,
              style: pw.TextStyle(
                  fontSize: tebal ? 12 : 10,
                  fontWeight: tebal ? pw.FontWeight.bold : null)),
        ],
      ),
    );
