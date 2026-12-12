import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/penyedia_pesanan.dart';
import '../theme/zenvora_warna.dart';

// Foto bukti transfer yang sudah diunggah. Diambil lewat API ber-token
// (bukan URL publik) karena bukti transfer adalah data keuangan.
class GambarBukti extends StatelessWidget {
  final int idPesanan;

  const GambarBukti({super.key, required this.idPesanan});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        constraints: const BoxConstraints(maxHeight: 280),
        width: double.infinity,
        color: ZWarna.permukaanTinggi,
        child: FutureBuilder<Uint8List>(
          future: context.read<PenyediaPesanan>().buktiBayar(idPesanan),
          builder: (context, snap) {
            if (snap.hasData && snap.data!.isNotEmpty) {
              return Image.memory(snap.data!, fit: BoxFit.contain);
            }
            if (snap.hasError) {
              return const SizedBox(
                height: 90,
                child: Center(
                  child: Text('Foto bukti belum dapat dimuat (offline?).',
                      style:
                          TextStyle(fontSize: 12, color: ZWarna.teksSekunder)),
                ),
              );
            }
            return const SizedBox(
              height: 90,
              child: Center(
                  child: CircularProgressIndicator(color: ZWarna.oranye)),
            );
          },
        ),
      ),
    );
  }
}
