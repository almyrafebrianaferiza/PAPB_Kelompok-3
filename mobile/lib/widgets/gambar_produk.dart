import 'package:flutter/material.dart';
import '../config/konfigurasi.dart';
import '../theme/zenvora_warna.dart';

/// Widget gambar produk dari backend dengan penanganan loading dan error
/// serta normalisasi host URL sesuai platform target.
class GambarProduk extends StatelessWidget {
  final String? gambarUrl;
  final double ukuranIkon;
  final BoxFit fit;
  final Color warnaLatar;

  const GambarProduk({
    super.key,
    required this.gambarUrl,
    this.ukuranIkon = 48,
    this.fit = BoxFit.cover,
    this.warnaLatar = ZWarna.permukaanTinggi,
  });

  Widget _wadahPlaceholder({
    required IconData ikon,
    String? keterangan,
  }) {
    final bool tampilkanTeks = keterangan != null && ukuranIkon >= 40;
    return ColoredBox(
      color: warnaLatar,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: ukuranIkon, color: ZWarna.teksNonaktif),
            if (tampilkanTeks) ...[
              const SizedBox(height: 6),
              Text(
                keterangan,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  color: ZWarna.teksSamar,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String? url = normalisasiUrlGambar(gambarUrl);
    if (url == null) {
      return _wadahPlaceholder(ikon: Icons.devices_other);
    }

    final double ukuranSpinner = (ukuranIkon * 0.55).clamp(16.0, 32.0);

    return Image.network(
      url,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        final total = loadingProgress.expectedTotalBytes;
        final nilai = total != null && total > 0
            ? loadingProgress.cumulativeBytesLoaded / total
            : null;
        return ColoredBox(
          color: warnaLatar,
          child: Center(
            child: SizedBox(
              width: ukuranSpinner,
              height: ukuranSpinner,
              child: CircularProgressIndicator(
                value: nilai,
                strokeWidth: 2,
                color: ZWarna.oranye,
              ),
            ),
          ),
        );
      },
      errorBuilder: (_, __, ___) => _wadahPlaceholder(
        ikon: Icons.broken_image_outlined,
        keterangan: 'Gambar gagal dimuat',
      ),
    );
  }
}
