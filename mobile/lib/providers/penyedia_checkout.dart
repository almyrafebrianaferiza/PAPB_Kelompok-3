import 'package:flutter/foundation.dart';
import '../exceptions/galat_api.dart';
import '../models/kurir.dart';
import '../models/metode_pembayaran.dart';
import '../services/repositori_toko.dart';

class PenyediaCheckout extends ChangeNotifier {
  final RepositoriToko _api;

  PenyediaCheckout(this._api);

  List<Kurir> _daftarKurir = [];
  List<MetodePembayaran> _daftarMetode = [];
  List<Map<String, dynamic>> _daftarKota = [];
  bool _sudahDimuat = false;

  List<Kurir> get daftarKurir => _daftarKurir;
  List<MetodePembayaran> get daftarMetode => _daftarMetode;
  List<Map<String, dynamic>> get daftarKota => _daftarKota;
  bool get sudahDimuat => _sudahDimuat;

  Future<void> muatOpsi() async {
    if (_sudahDimuat) return;

    final hasil = await Future.wait([
      _api.ambilKurir(),
      _api.ambilMetodePembayaran(),
      _muatKotaAman(),
    ]);

    _daftarKurir = hasil[0] as List<Kurir>;
    _daftarMetode = hasil[1] as List<MetodePembayaran>;
    _daftarKota = hasil[2] as List<Map<String, dynamic>>;
    _sudahDimuat = true;
    notifyListeners();
  }

  Future<List<Map<String, dynamic>>> _muatKotaAman() async {
    try {
      return await _api.ambilDaftarKota();
    } catch (_) {
      return [];
    }
  }

  Future<List<Kurir>> muatKurirKota(int kotaId) async {
    try {
      _daftarKurir = await _api.ambilKurir(kotaId: kotaId);
      notifyListeners();
      return _daftarKurir;
    } on GalatApi {
      return _daftarKurir;
    }
  }

  // Menyimpan opsi checkout selagi online agar form tetap bisa dibuka offline
  Future<void> siapkanUntukOffline() async {
    try {
      await Future.wait([
        _api.ambilKurir(),
        _api.ambilMetodePembayaran(),
        _api.ambilDaftarKota(),
      ]);
    } on GalatApi catch (_) {}
  }

  RepositoriToko get api => _api;
}
