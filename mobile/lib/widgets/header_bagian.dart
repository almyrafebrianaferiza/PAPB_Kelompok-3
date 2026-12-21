import 'package:flutter/material.dart';

import '../theme/zenvora_warna.dart';

/// Header bagian yang konsisten untuk judul + subjudul + aksi opsional.
class HeaderBagian extends StatelessWidget {
  final String judul;
  final String? subjudul;
  final String? teksAksi;
  final VoidCallback? saatAksi;
  final bool rataTengah;

  const HeaderBagian({
    super.key,
    required this.judul,
    this.subjudul,
    this.teksAksi,
    this.saatAksi,
    this.rataTengah = false,
  });

  @override
  Widget build(BuildContext context) {
    if (rataTengah) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            judul,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: ZWarna.hitam,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
          if (subjudul != null) ...[
            const SizedBox(height: 3),
            Text(
              subjudul!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: ZWarna.teksSamar,
                fontSize: 12.5,
              ),
            ),
          ],
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                judul,
                style: const TextStyle(
                  color: ZWarna.hitam,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
              ),
              if (subjudul != null) ...[
                const SizedBox(height: 2),
                Text(
                  subjudul!,
                  style: const TextStyle(
                    color: ZWarna.teksSamar,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (teksAksi != null && saatAksi != null)
          TextButton(
            onPressed: saatAksi,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  teksAksi!,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: ZWarna.oranye,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: ZWarna.oranye,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
