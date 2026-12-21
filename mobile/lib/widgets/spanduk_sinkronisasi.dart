import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/penyedia_antrean.dart';
import '../theme/zenvora_warna.dart';

// Bilah status di bawah layar: mode offline, antrean pembayaran, dan penolakan.
class SpandukSinkronisasi extends StatefulWidget {
  final Widget child;

  const SpandukSinkronisasi({super.key, required this.child});

  @override
  State<SpandukSinkronisasi> createState() => _SpandukSinkronisasiState();
}

class _SpandukSinkronisasiState extends State<SpandukSinkronisasi> {
  bool _yakinBatalkan = false;

  @override
  Widget build(BuildContext context) {
    final antrean = context.watch<PenyediaAntrean>();
    return ValueListenableBuilder<bool>(
      valueListenable: antrean.offline,
      builder: (context, offline, _) => Column(
        children: [
          Expanded(child: widget.child),
          if (antrean.pesanGagal != null)
            _bilah(
              'Pembayaran tertunda ditolak: ${antrean.pesanGagal}',
              ZWarna.galat,
              [_tombol('Tutup', antrean.tutupPesanGagal)],
            ),
          if (antrean.jumlah > 0)
            _bilah(
              _yakinBatalkan
                  ? 'Server mungkin sudah menerimanya. Cek riwayat setelah membatalkan.'
                  : '${antrean.jumlah} pembayaran menunggu koneksi',
              ZWarna.peringatan,
              [
                _tombol('Kirim', antrean.sinkronkan),
                _tombol(_yakinBatalkan ? 'Ya, batalkan' : 'Batalkan', () {
                  if (_yakinBatalkan) antrean.batalkanSemua();
                  setState(() => _yakinBatalkan = !_yakinBatalkan);
                }),
              ],
            )
          else if (offline)
            _bilah('Mode offline: menampilkan data tersimpan',
                ZWarna.peringatan, const []),
        ],
      ),
    );
  }

  Widget _bilah(String teks, Color warna, List<Widget> aksi) => Material(
        color: ZWarna.hitam,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                Icon(Icons.cloud_off_outlined, size: 18, color: warna),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    teks,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: ZWarna.putih,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                ...aksi,
              ],
            ),
          ),
        ),
      );

  Widget _tombol(String teks, VoidCallback saatDitekan) => TextButton(
        onPressed: saatDitekan,
        style: TextButton.styleFrom(
          foregroundColor: ZWarna.oranyeTerang,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          minimumSize: const Size(0, 32),
        ),
        child: Text(
          teks,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      );
}
