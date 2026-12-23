import 'package:flutter/material.dart';

import '../theme/zenvora_warna.dart';

/// Logo gambar Zenvorā (ikon Z + tulisan hitam) untuk latar terang, misalnya
/// pojok kiri atas AppBar. Ruang kosong transparan di atas dan bawah gambar
/// (isi logo hanya di 14,6%-75,5% tinggi) dipotong agar logo memenuhi [tinggi].
class LogoZenvoraGambar extends StatelessWidget {
  final double tinggi;

  const LogoZenvoraGambar({super.key, this.tinggi = 34});

  static const _bagianTerisi = 0.62;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Zenvora',
      image: true,
      child: SizedBox(
        height: tinggi,
        child: ClipRect(
          child: Align(
            alignment: const Alignment(0, -0.1),
            widthFactor: 1.0,
            heightFactor: _bagianTerisi,
            child: Image.asset(
              'assets/images/logo-zenvora-latar-terang.png',
              height: tinggi / _bagianTerisi,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
            ),
          ),
        ),
      ),
    );
  }
}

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
