import 'package:flutter/foundation.dart';
import '../enums/keadaan_muat.dart';
import '../exceptions/galat_api.dart';
import '../models/produk.dart';
import '../services/layanan_api.dart';

class PenyediaKatalog extends ChangeNotifier {
  final LayananApi _api;

  PenyediaKatalog(this._api);

  KeadaanMuat _keadaan = KeadaanMuat.memuat;
  GalatApi? _galat;
  List<Produk> _daftarProduk = [];
  int _halaman = 1;
  bool _apakahMemuatLagi = false;
  bool _adaHalamanBerikutnya = true;
  int _idPermintaan = 0;

  String _pencarian = '';
  String? _kategoriDipilih;

  final Map<int, Produk> _cacheRincian = {};

  KeadaanMuat get keadaan => _keadaan;
  GalatApi? get galat => _galat;
  List<Produk> get daftarProduk => _daftarProduk;
  bool get apakahMemuatLagi => _apakahMemuatLagi;
  bool get adaHalamanBerikutnya => _adaHalamanBerikutnya;
  String get pencarian => _pencarian;
  String? get kategoriDipilih => _kategoriDipilih;

  void aturPencarian(String nilai) {
    _pencarian = nilai.trim();
    notifyListeners();
  }

  void aturKategori(String? kategori) {
    _kategoriDipilih = kategori;
    notifyListeners();
  }

  Future<void> muatData({bool ulang = false}) async {
    final idPermintaan = ++_idPermintaan;

    if (ulang) {
      _keadaan = KeadaanMuat.memuat;
      _halaman = 1;
      _apakahMemuatLagi = false;
      _daftarProduk = [];
      _galat = null;
      notifyListeners();
    }

    try {
      final respon = await _api.daftarProduk(
        kategori: _kategoriDipilih,
        cari: _pencarian.isEmpty ? null : _pencarian,
        halaman: _halaman,
        perHalaman: 10,
      );

      if (idPermintaan != _idPermintaan) return;
      _daftarProduk = respon;
      _adaHalamanBerikutnya = respon.length >= 10;
      _keadaan = respon.isEmpty ? KeadaanMuat.kosong : KeadaanMuat.berhasil;
    } on GalatApi catch (e) {
      if (idPermintaan != _idPermintaan) return;
      _galat = e;
      _keadaan = KeadaanMuat.galat;
    }
    notifyListeners();
  }

  Future<void> muatHalamanBerikutnya() async {
    if (_apakahMemuatLagi || !_adaHalamanBerikutnya) return;

    final idPermintaan = _idPermintaan;
    _apakahMemuatLagi = true;
    notifyListeners();

    final halamanBaru = _halaman + 1;
    try {
      final respon = await _api.daftarProduk(
        kategori: _kategoriDipilih,
        cari: _pencarian.isEmpty ? null : _pencarian,
        halaman: halamanBaru,
        perHalaman: 10,
      );

      if (idPermintaan != _idPermintaan) return;
      _halaman = halamanBaru;
      _daftarProduk.addAll(respon);
      _adaHalamanBerikutnya = respon.length >= 10;
    } on GalatApi catch (_) {}
    _apakahMemuatLagi = false;
    notifyListeners();
  }

  Future<Produk> rincian(int id) async {
    if (_cacheRincian.containsKey(id)) return _cacheRincian[id]!;
    final p = await _api.rincianProduk(id);
    _cacheRincian[id] = p;
    return p;
  }
}
