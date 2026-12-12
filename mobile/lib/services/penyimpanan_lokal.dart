import 'package:shared_preferences/shared_preferences.dart';

// Penyimpanan teks sederhana di perangkat: salinan data server dan antrean pembayaran.
abstract class PenyimpananLokal {
  Future<String?> baca(String kunci);
  Future<void> tulis(String kunci, String nilai);
  Future<void> hapus(String kunci);
}

class PenyimpananPerangkat implements PenyimpananLokal {
  @override
  Future<String?> baca(String kunci) async =>
      (await SharedPreferences.getInstance()).getString(kunci);

  @override
  Future<void> tulis(String kunci, String nilai) async =>
      (await SharedPreferences.getInstance()).setString(kunci, nilai);

  @override
  Future<void> hapus(String kunci) async =>
      (await SharedPreferences.getInstance()).remove(kunci);
}

// Dipakai tes: tidak butuh plugin perangkat.
class PenyimpananMemori implements PenyimpananLokal {
  final Map<String, String> _isi = {};

  @override
  Future<String?> baca(String kunci) async => _isi[kunci];

  @override
  Future<void> tulis(String kunci, String nilai) async => _isi[kunci] = nilai;

  @override
  Future<void> hapus(String kunci) async => _isi.remove(kunci);
}
