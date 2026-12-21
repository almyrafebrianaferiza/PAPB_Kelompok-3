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
    final warna = terakhir ? ZWarna.oranye : ZWarna.teksNonaktif;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 18,
            child: Column(
              children: [
                Container(
                  width: terakhir ? 16 : 12,
                  height: terakhir ? 16 : 12,
                  margin: EdgeInsets.only(top: terakhir ? 2 : 4),
                  decoration: BoxDecoration(
                    color: terakhir ? ZWarna.oranyeLembut : ZWarna.permukaan,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: warna,
                      width: terakhir ? 2.5 : 2,
                    ),
                  ),
                  child: terakhir
                      ? Center(
                          child: Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: ZWarna.oranye,
                              shape: BoxShape.circle,
                            ),
                          ),
                        )
                      : null,
                ),
                if (!terakhir)
                  Expanded(child: Container(width: 2, color: ZWarna.batas)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: terakhir ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.pembaruanPosisi
                        ? r.catatan!
                        : _label[r.status] ?? r.status,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: terakhir ? ZWarna.hitam : ZWarna.charcoal,
                      fontWeight: terakhir ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${formatTanggal(r.waktu)} · ${_pelaku[r.oleh] ?? r.oleh}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: ZWarna.teksSamar,
                    ),
                  ),
                  // Catatan pembaruan posisi sudah tampil sebagai judul di atas
                  if (r.catatan != null && !r.pembaruanPosisi) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: ZWarna.permukaanTinggi,
                        borderRadius: BorderRadius.circular(ZRadius.kecil),
                      ),
                      child: Text(
                        r.catatan!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: ZWarna.teksSekunder,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
