import 'dart:math';

// Kunci idempoten acak 128-bit (32 digit heksadesimal).
String buatKunciIdempoten() {
  final acak = Random.secure();
  return List<int>.generate(16, (_) => acak.nextInt(256))
      .map((b) => b.toRadixString(16).padLeft(2, '0'))
      .join();
}

// Satu permintaan pembayaran yang belum dipastikan diterima server.
// Kunci idempoten disimpan bersama datanya agar pengiriman ulang
// (termasuk setelah aplikasi ditutup) memakai kunci yang sama.
class AksiTertunda {
  static const checkout = 'checkout';
  static const konfirmasi = 'konfirmasi';
  // Unggah bukti transfer; foto (sudah diperkecil) disimpan base64 di data
  static const bukti = 'bukti';

  final String jenis;
  final String kunci;
  final Map<String, dynamic> data;

  AksiTertunda({required this.jenis, required this.kunci, required this.data});

  factory AksiTertunda.fromJson(Map<String, dynamic> json) => AksiTertunda(
        jenis: json['jenis'] as String,
        kunci: json['kunci'] as String,
        data: json['data'] as Map<String, dynamic>,
      );

  Map<String, dynamic> toJson() =>
      {'jenis': jenis, 'kunci': kunci, 'data': data};
}
