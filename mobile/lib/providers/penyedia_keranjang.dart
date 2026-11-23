import 'package:flutter/foundation.dart';
import '../enums/keadaan_muat.dart';
import '../exceptions/galat_api.dart';
import '../models/keranjang.dart';
import '../services/layanan_api.dart';

class PenyediaKeranjang extends ChangeNotifier {
  final LayananApi _api;

  PenyediaKeranjang(this._api);

  KeadaanMuat _keadaan = KeadaanMuat.memuat;
  GalatApi? _galat;
  Keranjang? _keranjang;

  KeadaanMuat get keadaan => _keadaan;
  GalatApi? get galat => _galat;
  Keranjang? get keranjang => _keranjang;
  int get totalItem => _keranjang?.totalJumlah ?? 0;

  Future<void> muat() async {
    _keadaan = KeadaanMuat.memuat;
    _galat = null;
    notifyListeners();

    try {
      _keranjang = await _api.ambilKeranjang();
      _keadaan = KeadaanMuat.berhasil;
    } on GalatApi catch (e) {
      _galat = e;
      _keadaan = KeadaanMuat.galat;
    }
    notifyListeners();
  }

  Future<void> muatDiam() async {
    try {
      _keranjang = await _api.ambilKeranjang();
      _keadaan = KeadaanMuat.berhasil;
      _galat = null;
    } on GalatApi catch (_) {}
    notifyListeners();
  }

  Future<void> tambah(int produkId, int jumlah) async {
    await _api.tambahKeranjang(produkId, jumlah);
    await muatDiam();
  }

  Future<void> ubah(int idItem, int jumlahBaru) async {
    if (jumlahBaru <= 0) {
      await hapus(idItem);
      return;
    }
    await _api.ubahJumlahKeranjang(idItem, jumlahBaru);
    await muatDiam();
  }

  Future<void> hapus(int idItem) async {
    await _api.hapusItemKeranjang(idItem);
    await muatDiam();
  }

  void bersihkan() {
    _keranjang = null;
    _keadaan = KeadaanMuat.memuat;
    notifyListeners();
  }
}
