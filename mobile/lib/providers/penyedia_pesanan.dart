import 'package:flutter/foundation.dart';
import '../enums/keadaan_muat.dart';
import '../exceptions/galat_api.dart';
import '../models/aksi_tertunda.dart';
import '../models/rincian_pesanan.dart';
import '../models/ringkasan_pesanan.dart';
import '../services/repositori_toko.dart';

class PenyediaPesanan extends ChangeNotifier {
  final RepositoriToko _api;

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

    final lokal = await _api.riwayatPesananLokal();
    if (lokal != null) {
      _daftar = lokal;
      _keadaan = lokal.isEmpty ? KeadaanMuat.kosong : KeadaanMuat.berhasil;
      notifyListeners();
    }

    try {
      _daftar = await _api.riwayatPesanan();
      _keadaan = _daftar.isEmpty ? KeadaanMuat.kosong : KeadaanMuat.berhasil;
    } on GalatApi catch (e) {
      if (lokal == null || !e.bisaDicobaLagi) {
        _galat = e;
        _keadaan = KeadaanMuat.galat;
      }
    }
    notifyListeners();
  }

  Future<RincianPesanan> rincian(int id) async {
    if (_cacheRincian.containsKey(id)) return _cacheRincian[id]!;
    final p = await _api.rincianPesanan(id);
    _cacheRincian[id] = p;
    return p;
  }

  // Untuk batal & selesai: tidak diantrekan karena bukan pembayaran, jadi
  // perlu online. Kunci idempoten tetap dikirim agar tombol yang ditekan
  // ulang setelah jawaban server hilang dibalas sukses, bukan 409.
  Future<RincianPesanan> ubahStatus(int id, String status) async {
    final p = await _api.ubahStatusPesanan(id, status,
        kunciIdempoten: buatKunciIdempoten());
    _cacheRincian[id] = p;
    _daftar = [
      for (final r in _daftar)
        r.id == id
            ? RingkasanPesanan(
                id: r.id,
                nomorPesanan: r.nomorPesanan,
                status: p.status,
                total: r.total,
                jumlahBarang: r.jumlahBarang,
                dibuatPada: r.dibuatPada,
              )
            : r,
    ];
    notifyListeners();
    return p;
  }

  // Foto bukti transfer milik pesanan ini (disimpan agar tidak diunduh ulang)
  final Map<int, Future<Uint8List>> _cacheBukti = {};

  Future<Uint8List> buktiBayar(int id) {
    final tersimpan = _cacheBukti[id];
    if (tersimpan != null) return tersimpan;

    final unduhan = _api.ambilBuktiBayar(id);
    _cacheBukti[id] = unduhan;
    // Gagal (mis. offline) tidak disimpan agar bisa dicoba lagi nanti
    unduhan.then((_) {}, onError: (Object _) => _cacheBukti.remove(id));
    return unduhan;
  }

  // Diubah setiap kali server memberi tahu ada perubahan pesanan (notifikasi
  // push saat aplikasi terbuka). [versi] selalu naik agar notifikasi kedua
  // untuk pesanan yang sama tetap memicu; id null = pesanan mana pun.
  final ValueNotifier<({int versi, int? id})> pesananDiperbarui =
      ValueNotifier((versi: 0, id: null));

  Future<void> segarkanDariServer(int? idPesanan) async {
    if (idPesanan != null) {
      hapusCache(idPesanan);
    } else {
      invalidasi();
    }
    pesananDiperbarui.value =
        (versi: pesananDiperbarui.value.versi + 1, id: idPesanan);
    await muat();
  }

  void hapusCache(int id) {
    _cacheBukti.remove(id);
    _cacheRincian.remove(id);
  }

  void invalidasi() {
    _cacheRincian.clear();
    _cacheBukti.clear();
  }

  // Membuang seluruh data pesanan (saat pembeli keluar)
  void bersihkan() {
    invalidasi();
    _daftar = [];
    _keadaan = KeadaanMuat.memuat;
    _galat = null;
    notifyListeners();
  }
}
