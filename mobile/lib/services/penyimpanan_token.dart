import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// Penyimpanan token JWT. Terpisah dari PenyimpananLokal karena token adalah
// rahasia: di Android disimpan terenkripsi (Keystore), bukan teks biasa.
abstract class PenyimpananToken {
  Future<String?> baca();
  Future<void> simpan(String token);
  Future<void> hapus();
}

class PenyimpananTokenAman implements PenyimpananToken {
  static const String _kunci = 'zenvora_jwt';

  final FlutterSecureStorage _gudang;

  PenyimpananTokenAman([FlutterSecureStorage? gudang])
      : _gudang = gudang ?? const FlutterSecureStorage();

  @override
  Future<String?> baca() => _gudang.read(key: _kunci);

  @override
  Future<void> simpan(String token) => _gudang.write(key: _kunci, value: token);

  @override
  Future<void> hapus() => _gudang.delete(key: _kunci);
}

// Dipakai tes: tidak butuh plugin perangkat.
class PenyimpananTokenMemori implements PenyimpananToken {
  String? _token;

  @override
  Future<String?> baca() async => _token;

  @override
  Future<void> simpan(String token) async => _token = token;

  @override
  Future<void> hapus() async => _token = null;
}
