import 'package:flutter/material.dart';

import '../models/rincian_pesanan.dart';
import '../services/pembuat_invoice.dart' show formatTanggal;
import '../theme/zenvora_warna.dart';

const _label = {
  'menunggu_pembayaran': 'Pesanan dibuat, menunggu pembayaran',
  'menunggu_konfirmasi': 'Menunggu konfirmasi',
  'dibayar': 'Pembayaran diterima',
  'diproses': 'Pesanan dikemas',
  'dikirim': 'Pesanan dikirim',
  'selesai': 'Pesanan selesai',
  'dibatalkan': 'Pesanan dibatalkan',
};

const _pelaku = {
  'pembeli': 'Pembeli',
  'admin': 'Penjual',
  'midtrans': 'Midtrans',
  'sistem': 'Sistem',
};

/// Linimasa lacak pesanan; [riwayat] berurut dari yang paling lama.
class LinimasaStatus extends StatelessWidget {
  final List<RiwayatStatus> riwayat;

  const LinimasaStatus({super.key, required this.riwayat});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < riwayat.length; i++)
          _langkah(riwayat[i], terakhir: i == riwayat.length - 1),
      ],
    );
  }

  Widget _langkah(RiwayatStatus r, {required bool terakhir}) {
    final warna = terakhir ? ZWarna.oranye : ZWarna.teksSekunder;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.only(top: 3),
                decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
              ),
              if (!terakhir)
                Expanded(child: Container(width: 2, color: ZWarna.batas)),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: terakhir ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.pembaruanPosisi
                        ? r.catatan!
                        : _label[r.status] ?? r.status,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            terakhir ? FontWeight.bold : FontWeight.w500),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${formatTanggal(r.waktu)} · ${_pelaku[r.oleh] ?? r.oleh}',
                    style: const TextStyle(
                        fontSize: 11, color: ZWarna.teksSekunder),
                  ),
                  if (r.catatan != null && !r.pembaruanPosisi)
                    Text(r.catatan!, style: const TextStyle(fontSize: 11.5)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
