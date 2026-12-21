import 'package:flutter/foundation.dart';
import '../exceptions/galat_api.dart';
import '../models/kota_tujuan.dart';
import '../models/kurir.dart';
import '../models/metode_pembayaran.dart';
import '../services/repositori_toko.dart';

class PenyediaCheckout extends ChangeNotifier {
  final RepositoriToko _api;

  PenyediaCheckout(this._api);

  List<Kurir> _daftarKurir = [];
  List<MetodePembayaran> _daftarMetode = [];
  List<KotaTujuan> _daftarKota = [];
  bool _sudahDimuat = false;
  bool _sedangMuatKurir = false;
  int _nomorPermintaanKurir = 0;

  // Kosong sampai kota tujuan dipilih: kurir bergantung pada zona kota.
  List<Kurir> get daftarKurir => _daftarKurir;
  List<MetodePembayaran> get daftarMetode => _daftarMetode;
  List<KotaTujuan> get daftarKota => _daftarKota;
  bool get sudahDimuat => _sudahDimuat;
  bool get sedangMuatKurir => _sedangMuatKurir;

  Future<void> muatOpsi() async {
    // Kurir dari kunjungan checkout sebelumnya mungkin memakai berat keranjang lama.
    _daftarKurir = [];
    if (_sudahDimuat) return;

    final hasil = await Future.wait([
      _api.ambilMetodePembayaran(),
      _muatKotaAman(),
    ]);

    _daftarMetode = hasil[0] as List<MetodePembayaran>;
    _daftarKota = hasil[1] as List<KotaTujuan>;
    _sudahDimuat = true;
    notifyListeners();
  }

  Future<List<KotaTujuan>> _muatKotaAman() async {
    try {
      return await _api.ambilDaftarKota();
    } on GalatApi {
      return [];
    }
  }

  // Memuat kurir yang melayani zona kota. Bila server tak terjangkau, daftar
  // semua kurir yang tersimpan disaring di perangkat; server tetap memeriksa ulang.
  Future<List<Kurir>> muatKurirKota(KotaTujuan kota) async {
    final nomor = ++_nomorPermintaanKurir;
    _sedangMuatKurir = true;
    notifyListeners();

    List<Kurir> hasil;
    try {
      hasil = await _api.ambilKurir(kotaId: kota.id);
    } on GalatApi {
      try {
        hasil = (await _api.ambilKurir())
            .where((k) => k.zona == kota.zona)
            .toList();
      } on GalatApi {
        hasil = [];
      }
    }

    // Kota lain dipilih sebelum jawaban ini tiba: abaikan.
    if (nomor != _nomorPermintaanKurir) return _daftarKurir;

    _daftarKurir = hasil;
    _sedangMuatKurir = false;
    notifyListeners();
    return _daftarKurir;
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
