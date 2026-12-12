import 'package:flutter/foundation.dart';
import '../enums/keadaan_muat.dart';
import '../exceptions/galat_api.dart';
import '../models/keranjang.dart';
import '../services/repositori_toko.dart';

class PenyediaKeranjang extends ChangeNotifier {
  final RepositoriToko _api;

  PenyediaKeranjang(this._api);

  KeadaanMuat _keadaan = KeadaanMuat.memuat;
  GalatApi? _galat;
  Keranjang? _keranjang;

  // Diisi dari main(): menolak perubahan selagi ada checkout tertunda
  Future<void> Function()? sebelumUbah;

  KeadaanMuat get keadaan => _keadaan;
  GalatApi? get galat => _galat;
  Keranjang? get keranjang => _keranjang;
  int get totalItem => _keranjang?.totalJumlah ?? 0;

  Future<void> muat() async {
    _keadaan = KeadaanMuat.memuat;
    _galat = null;
    notifyListeners();

    // Tampilkan salinan di perangkat dulu, baru segarkan dari server
    final lokal = await _api.keranjangLokal();
    if (lokal != null) {
      _keranjang = lokal;
      _keadaan = KeadaanMuat.berhasil;
      notifyListeners();
    }

    try {
      _keranjang = await _api.ambilKeranjang();
      _keadaan = KeadaanMuat.berhasil;
    } on GalatApi catch (e) {
      if (lokal == null || !e.bisaDicobaLagi) {
        _galat = e;
        _keadaan = KeadaanMuat.galat;
      }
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
    await sebelumUbah?.call();
    await _api.tambahKeranjang(produkId, jumlah);
    await muatDiam();
  }

  Future<void> ubah(int idItem, int jumlahBaru) async {
    if (jumlahBaru <= 0) {
      await hapus(idItem);
      return;
    }
    await sebelumUbah?.call();
    await _api.ubahJumlahKeranjang(idItem, jumlahBaru);
    await muatDiam();
  }

  Future<void> hapus(int idItem) async {
    await sebelumUbah?.call();
    await _api.hapusItemKeranjang(idItem);
    await muatDiam();
  }

  void bersihkan() {
    _keranjang = null;
    _keadaan = KeadaanMuat.memuat;
    notifyListeners();
  }
}
