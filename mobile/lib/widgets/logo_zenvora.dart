import 'package:flutter/material.dart';

import '../theme/zenvora_warna.dart';

/// Wordmark minimalis Zenvorā untuk latar terang (putih/off-white).
class LogoZenvora extends StatelessWidget {
  final double ukuran;
  final bool tampilkanSubjudul;

  const LogoZenvora({
    super.key,
    this.ukuran = 22,
    this.tampilkanSubjudul = false,
  });

  @override
  Widget build(BuildContext context) {
    final tinggiIkon = ukuran * 1.35;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: tinggiIkon,
          height: tinggiIkon,
          decoration: BoxDecoration(
            gradient: ZWarna.gradienUtama,
            borderRadius: BorderRadius.circular(tinggiIkon * 0.3),
            boxShadow: [
              BoxShadow(
                color: ZWarna.oranye.withValues(alpha: 0.25),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            'Z',
            style: TextStyle(
              color: ZWarna.putih,
              fontSize: ukuran * 0.85,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
        ),
        SizedBox(width: ukuran * 0.42),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RichText(
              text: TextSpan(
                style: TextStyle(
                  fontFamily: 'Poppins',
                  color: ZWarna.hitam,
                  fontSize: ukuran,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  height: 1.05,
                ),
                children: const [
                  TextSpan(text: 'Zenvorā'),
                  TextSpan(
                    text: '.',
                    style: TextStyle(color: ZWarna.oranye),
                  ),
                ],
              ),
            ),
            if (tampilkanSubjudul)
              Text(
                'Find your everyday tech',
                style: TextStyle(
                  color: ZWarna.teksSamar,
                  fontSize: ukuran * 0.48,
                  fontWeight: FontWeight.w400,
                  height: 1.15,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
