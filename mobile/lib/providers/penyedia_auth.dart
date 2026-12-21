import 'package:flutter/foundation.dart';
import '../exceptions/galat_api.dart';
import '../models/pelanggan.dart';
import '../services/repositori_auth.dart';

enum StatusAuth {
  // Sesi sedang dipulihkan dari token tersimpan
  memuat,
  belumMasuk,
  masuk,
}

// Sesi pembeli: menyimpan siapa yang sedang masuk dan menjalankan
// masuk/daftar/keluar. Dibuat satu kali di atas semua provider lain.
class PenyediaAuth extends ChangeNotifier {
  final RepositoriAuth _api;

  PenyediaAuth(this._api) {
    _api.saatSesiBerakhir = _sesiBerakhir;
  }

  StatusAuth _status = StatusAuth.memuat;
  Pelanggan? _pelanggan;
  String? _pesan;
  Map<String, List<String>> _errorKolom = {};
  bool _sedangProses = false;

  // Diisi dari susunAplikasi: membuang data pembeli di provider lain
  // (keranjang, pesanan, antrean) saat keluar.
  Future<void> Function()? saatKeluar;

  StatusAuth get status => _status;
  Pelanggan? get pelanggan => _pelanggan;
  String? get pesan => _pesan;
  bool get sedangProses => _sedangProses;

  String? errorKolom(String kolom) {
    final daftar = _errorKolom[kolom];
    return daftar == null || daftar.isEmpty ? null : daftar.first;
  }

  // Menghapus pesan/galat kolom sisa layar sebelumnya
  void hapusPesan() {
    _pesan = null;
    _errorKolom = {};
    notifyListeners();
  }

  Future<void> pulihkanSesi() async {
    _status = StatusAuth.memuat;
    notifyListeners();
    try {
      _pelanggan = await _api.pulihkanSesi();
      _status = _pelanggan == null ? StatusAuth.belumMasuk : StatusAuth.masuk;
    } on GalatApi catch (e) {
      _pesan = e.pesan;
      _status = StatusAuth.belumMasuk;
    }
    notifyListeners();
  }

  // true bila berhasil; bila gagal, [pesan] dan [errorKolom] terisi
  Future<bool> masuk(String email, String password) => _jalankan(() async {
        _pelanggan = await _api.masuk(email.trim(), password);
      });

  Future<bool> daftar({
    required String nama,
    required String email,
    required String password,
    required String konfirmasi,
    String? noHp,
  }) =>
      _jalankan(() async {
        _pelanggan = await _api.daftar(
          nama: nama.trim(),
          email: email.trim(),
          password: password,
          konfirmasi: konfirmasi,
          noHp: noHp?.trim(),
        );
      });

  // true bila tersimpan; bila gagal, [pesan] dan [errorKolom] terisi
  Future<bool> ubahProfil({required String nama, String? noHp}) =>
      _jalankan(() async {
        final hp = noHp?.trim();
        _pelanggan = await _api.ubahProfil(
          nama: nama.trim(),
          noHp: hp == null || hp.isEmpty ? null : hp,
        );
      });

  Future<void> keluar() async {
    await _api.keluar();
    await _akhiriSesi(null);
  }

  Future<bool> _jalankan(Future<void> Function() aksi) async {
    _sedangProses = true;
    _pesan = null;
    _errorKolom = {};
    notifyListeners();

    var berhasil = false;
    try {
      await aksi();
      _status = StatusAuth.masuk;
      berhasil = true;
    } on ValidasiException catch (e) {
      _pesan = e.pesan;
      _errorKolom = e.errors;
    } on GalatApi catch (e) {
      _pesan = e.pesan;
    }
    _sedangProses = false;
    notifyListeners();
    return berhasil;
  }

  // Token ditolak server di permintaan biasa (kedaluwarsa atau dicabut)
  void _sesiBerakhir() {
    if (_status != StatusAuth.masuk) return;
    _akhiriSesi('Sesi berakhir, silakan masuk kembali');
  }

  Future<void> _akhiriSesi(String? pesan) async {
    _pelanggan = null;
    _status = StatusAuth.belumMasuk;
    _pesan = pesan;
    notifyListeners();
    await saatKeluar?.call();
  }
}
