import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../models/rincian_pesanan.dart';
import '../theme/zenvora_warna.dart';

// Instruksi transfer bank untuk pesanan "Transfer Manual" yang belum dibayar:
// rekening tujuan & nominal bisa disalin, plus alasan bila bukti ditolak.
class KartuTransfer extends StatelessWidget {
  final RincianPesanan pesanan;

  const KartuTransfer({super.key, required this.pesanan});

  static final _rupiah =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);

  @override
  Widget build(BuildContext context) {
    final rekening = pesanan.rekeningTujuan ?? const {};
    final catatan = pesanan.catatanPenolakanBukti;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ZWarna.permukaan,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: ZWarna.oranye.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.account_balance_outlined,
                  size: 18, color: ZWarna.oranye),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Instruksi Transfer Bank',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          if (catatan != null && catatan.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: ZWarna.galat.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: ZWarna.galat.withValues(alpha: 0.4)),
              ),
              child: Text(
                'Bukti sebelumnya ditolak penjual: $catatan. '
                'Silakan unggah ulang bukti yang benar.',
                style: const TextStyle(fontSize: 12, color: ZWarna.galat),
              ),
            ),
          ],
          const SizedBox(height: 12),
          _Baris(label: 'Bank', nilai: '${rekening['bank'] ?? '-'}'),
          _Baris(
            label: 'Nomor Rekening',
            nilai: '${rekening['nomor'] ?? '-'}',
            // Disalin tanpa spasi agar langsung bisa ditempel di m-banking
            teksSalin: '${rekening['nomor'] ?? ''}'.replaceAll(' ', ''),
            tebal: true,
          ),
          _Baris(label: 'Atas Nama', nilai: '${rekening['atas_nama'] ?? '-'}'),
          const Divider(height: 20, color: ZWarna.batas),
          _Baris(
            label: 'Jumlah Transfer',
            nilai: _rupiah.format(pesanan.total),
            teksSalin: '${pesanan.total}',
            tebal: true,
            warna: ZWarna.oranye,
          ),
          const SizedBox(height: 8),
          const Text(
            'Transfer sesuai jumlah di atas, lalu unggah foto/tangkapan layar '
            'bukti transfer. Penjual akan memverifikasi pembayaran Anda.',
            style: TextStyle(fontSize: 11.5, color: ZWarna.teksSekunder),
          ),
        ],
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  final String label;
  final String nilai;
  final String? teksSalin;
  final bool tebal;
  final Color? warna;

  const _Baris({
    required this.label,
    required this.nilai,
    this.teksSalin,
    this.tebal = false,
    this.warna,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 116,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 12.5, color: ZWarna.teksSekunder)),
          ),
          Expanded(
            child: Text(
              nilai,
              style: TextStyle(
                fontSize: tebal ? 14 : 13,
                fontWeight: tebal ? FontWeight.bold : FontWeight.w500,
                color: warna ?? ZWarna.putih,
              ),
            ),
          ),
          if (teksSalin != null)
            IconButton(
              tooltip: 'Salin $label',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.copy_rounded,
                  size: 18, color: ZWarna.teksSekunder),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: teksSalin!));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$label disalin')),
                );
              },
            ),
        ],
      ),
    );
  }
}
