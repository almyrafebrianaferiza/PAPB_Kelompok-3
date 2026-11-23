import 'package:flutter/foundation.dart';
import '../enums/keadaan_muat.dart';
import '../exceptions/galat_api.dart';
import '../models/rincian_pesanan.dart';
import '../models/ringkasan_pesanan.dart';
import '../services/layanan_api.dart';

class PenyediaPesanan extends ChangeNotifier {
  final LayananApi _api;

  PenyediaPesanan(this._api);

  KeadaanMuat _keadaan = KeadaanMuat.memuat;
  GalatApi? _galat;
  List<RingkasanPesanan> _daftar = [];
  final Map<int, RincianPesanan> _cacheRincian = {};

  KeadaanMuat get keadaan => _keadaan;
  GalatApi? get galat => _galat;
  List<RingkasanPesanan> get daftar => _daftar;

  Future<void> muat() async {
    _keadaan = KeadaanMuat.memuat;
    _galat = null;
    notifyListeners();

    try {
      _daftar = await _api.riwayatPesanan();
      _keadaan = _daftar.isEmpty ? KeadaanMuat.kosong : KeadaanMuat.berhasil;
    } on GalatApi catch (e) {
      _galat = e;
      _keadaan = KeadaanMuat.galat;
    }
    notifyListeners();
  }

  Future<RincianPesanan> rincian(int id) async {
    if (_cacheRincian.containsKey(id)) return _cacheRincian[id]!;
    final p = await _api.rincianPesanan(id);
    _cacheRincian[id] = p;
    return p;
  }

  Future<RincianPesanan> ubahStatus(int id, String status) async {
    final p = await _api.ubahStatusPesanan(id, status);
    _cacheRincian[id] = p;
    await muat();
    return p;
  }

  void hapusCache(int id) {
    _cacheRincian.remove(id);
  }

  void invalidasi() {
    _cacheRincian.clear();
  }
}
