import 'package:flutter/material.dart';

/// Design tokens aplikasi Zenvorā — gaya modern, minimalis, dominan putih
/// dengan aksen oranye (#F45A1E) dan teks hitam/charcoal (#171717).
abstract final class ZWarna {
  // Netral & permukaan
  static const latar = Color(0xFFFAFAF8);
  static const permukaan = Color(0xFFFFFFFF);
  static const permukaanTinggi = Color(0xFFF3F3F0);
  static const batas = Color(0xFFEAEAEA);

  // Teks
  static const hitam = Color(0xFF171717);
  static const charcoal = Color(0xFF333333);
  static const teksSekunder = Color(0xFF555555);
  static const teksSamar = Color(0xFF777777);
  static const teksNonaktif = Color(0xFFA3A3A3);
  static const putih = Color(0xFFFFFFFF);

  // Aksen utama (orange)
  static const oranye = Color(0xFFF45A1E);
  static const oranyeGelap = Color(0xFFDD4813);
  static const oranyeTerang = Color(0xFFF97316);
  static const oranyeLembut = Color(0xFFFFF0E8);
  static const kuning = Color(0xFFFFB020);
  static const kuningLembut = Color(0xFFFFF6E0);

  // Status semantik
  static const sukses = Color(0xFF23865B);
  static const suksesLembut = Color(0xFFE9F5EF);
  static const peringatan = Color(0xFFB4690E);
  static const peringatanLembut = Color(0xFFFFF5E6);
  static const galat = Color(0xFFD94343);
  static const galatLembut = Color(0xFFFCECEC);
  static const info = Color(0xFF2563EB);
  static const infoLembut = Color(0xFFEEF4FF);

  static const gradienUtama = LinearGradient(
    begin: Alignment(-0.8, -0.4),
    end: Alignment(0.9, 0.6),
    colors: [oranyeGelap, oranye, oranyeTerang],
    stops: [0.0, 0.55, 1.0],
  );

  static const gradienAksen = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [oranye, oranyeTerang],
  );

  /// Gradasi oranye sangat lembut dari atas ke bawah untuk latar dasar katalog.
  static const gradienLatarKatalog = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFFFEFE6),
      Color(0xFFFFF8F4),
      latar,
      latar,
    ],
    stops: [0.0, 0.24, 0.56, 1.0],
  );
}

abstract final class ZRadius {
  static const kecil = 8.0;
  static const sedang = 12.0;
  static const besar = 16.0;
  static const ekstra = 20.0;
  static const penuh = 999.0;
}

abstract final class ZBayangan {
  static List<BoxShadow> get halus => [
        BoxShadow(
          color: const Color(0xFF171717).withValues(alpha: 0.05),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> get mengambang => [
        BoxShadow(
          color: const Color(0xFF171717).withValues(alpha: 0.08),
          blurRadius: 20,
          offset: const Offset(0, -4),
        ),
      ];

  static List<BoxShadow> get aksen => [
        BoxShadow(
          color: ZWarna.oranye.withValues(alpha: 0.22),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ];
}

ButtonStyle tombolUtama({bool penuh = true}) {
  return ElevatedButton.styleFrom(
    backgroundColor: ZWarna.oranye,
    foregroundColor: ZWarna.putih,
    disabledBackgroundColor: ZWarna.permukaanTinggi,
    disabledForegroundColor: ZWarna.teksNonaktif,
    elevation: 0,
    shadowColor: Colors.transparent,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
    minimumSize: penuh ? const Size.fromHeight(50) : const Size(0, 48),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ZRadius.sedang + 2),
    ),
    textStyle: const TextStyle(
      fontFamily: 'Poppins',
      fontSize: 14.5,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
    ),
  ).copyWith(
    overlayColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.pressed)) {
        return ZWarna.oranyeGelap.withValues(alpha: 0.25);
      }
      if (states.contains(WidgetState.hovered)) {
        return ZWarna.oranyeGelap.withValues(alpha: 0.12);
      }
      return null;
    }),
  );
}

ButtonStyle tombolBahaya({bool penuh = true}) {
  return ElevatedButton.styleFrom(
    backgroundColor: ZWarna.galat,
    foregroundColor: ZWarna.putih,
    elevation: 0,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
    minimumSize: penuh ? const Size.fromHeight(50) : const Size(0, 48),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ZRadius.sedang + 2),
    ),
    textStyle: const TextStyle(
      fontFamily: 'Poppins',
      fontSize: 14.5,
      fontWeight: FontWeight.w600,
    ),
  );
}

ButtonStyle tombolSekunder({bool penuh = true}) {
  return OutlinedButton.styleFrom(
    foregroundColor: ZWarna.hitam,
    backgroundColor: ZWarna.permukaan,
    side: const BorderSide(color: ZWarna.batas, width: 1.2),
    elevation: 0,
    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
    minimumSize: penuh ? const Size.fromHeight(50) : const Size(0, 48),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ZRadius.sedang + 2),
    ),
    textStyle: const TextStyle(
      fontFamily: 'Poppins',
      fontSize: 14.5,
      fontWeight: FontWeight.w600,
    ),
  );
}

InputDecoration dekorasiInput({
  required String label,
  String? petunjuk,
  String? pesanGalat,
  Widget? awalan,
  Widget? akhiran,
}) {
  return InputDecoration(
    labelText: label,
    hintText: petunjuk,
    errorText: pesanGalat,
    prefixIcon: awalan,
    suffixIcon: akhiran,
    filled: true,
    fillColor: ZWarna.permukaan,
    labelStyle: const TextStyle(color: ZWarna.teksSamar, fontSize: 14),
    floatingLabelStyle: const TextStyle(
      color: ZWarna.oranye,
      fontSize: 13,
      fontWeight: FontWeight.w600,
    ),
    hintStyle: const TextStyle(color: ZWarna.teksSamar, fontSize: 14),
    errorStyle: const TextStyle(color: ZWarna.galat, fontSize: 12),
    prefixIconColor: ZWarna.teksSamar,
    suffixIconColor: ZWarna.teksSamar,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(ZRadius.sedang),
      borderSide: const BorderSide(color: ZWarna.batas),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(ZRadius.sedang),
      borderSide: const BorderSide(color: ZWarna.batas),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(ZRadius.sedang),
      borderSide: const BorderSide(color: ZWarna.oranye, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(ZRadius.sedang),
      borderSide: const BorderSide(color: ZWarna.galat),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(ZRadius.sedang),
      borderSide: const BorderSide(color: ZWarna.galat, width: 1.5),
    ),
  );
}
