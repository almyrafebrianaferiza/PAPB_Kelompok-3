import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../exceptions/galat_api.dart';
import '../models/aksi_tertunda.dart';
import '../models/rincian_pesanan.dart';
import '../services/repositori_toko.dart';
import '../services/penyimpanan_lokal.dart';

// Antrean checkout (pola "outbox"): setiap aksi DISIMPAN dulu di perangkat,
// baru dikirim. Aksi dihapus hanya setelah server memberi jawaban pasti.
class PenyediaAntrean extends ChangeNotifier {
  static const _kunciSimpan = 'antrean_pembayaran';

  final RepositoriToko _api;
  final PenyimpananLokal _lokal;
  final Duration jedaCobaUlang;
  final void Function()? saatTerkirim;

  final List<AksiTertunda> _antrean = [];
  final Map<String, Future<RincianPesanan>> _sedangDikirim = {};
  late final Future<void> _siap;
  Timer? _pewaktu;
  String? _pesanGagal;

  PenyediaAntrean(
    this._api,
    this._lokal, {
    this.jedaCobaUlang = const Duration(seconds: 10),
    this.saatTerkirim,
  }) {
    _siap = _pulihkan();
  }

  int get jumlah => _antrean.length;
  String? get pesanGagal => _pesanGagal;
  ValueListenable<bool> get offline => _api.offline;
  bool get adaCheckout => _antrean.any((a) => a.jenis == AksiTertunda.checkout);

  // Mengembalikan null bila belum terkirim dan masih menunggu di antrean.
  Future<RincianPesanan?> checkout({
    required int kotaId,
    required int kurirId,
    required int metodePembayaranId,
    required String namaPenerima,
    required String alamatPenerima,
    double? latPenerima,
    double? lngPenerima,
  }) =>
      _antrekan(
        AksiTertunda.checkout,
        {
          'kota_id': kotaId,
          'kurir_id': kurirId,
          'metode_pembayaran_id': metodePembayaranId,
          'nama_penerima': namaPenerima,
          'alamat_penerima': alamatPenerima,
          if (latPenerima != null && lngPenerima != null) ...{
            'lat_penerima': latPenerima,
            'lng_penerima': lngPenerima,
          },
        },
        (a) => a.jenis == AksiTertunda.checkout,
      );

  Future<RincianPesanan?> _antrekan(
    String jenis,
    Map<String, dynamic> data,
    bool Function(AksiTertunda) samaDengan,
  ) async {
    await _siap;
    _pesanGagal = null;

    // Aksi serupa yang masih menunggu dipakai ulang, tidak digandakan.
    var aksi = _antrean.where(samaDengan).firstOrNull;
    if (aksi == null) {
      aksi =
          AksiTertunda(jenis: jenis, kunci: buatKunciIdempoten(), data: data);
      _antrean.add(aksi);
      await _simpan();
      notifyListeners();
    }

    try {
      return await _kirimSekali(aksi);
    } on GalatApi catch (e) {
      if (e.bisaDicobaLagi) return null;
      rethrow;
    }
  }

  Future<void> sinkronkan() async {
    await _siap;
    for (final aksi in List.of(_antrean)) {
      try {
        await _kirimSekali(aksi);
      } on GalatApi catch (e) {
        if (e.bisaDicobaLagi) break; // masih terputus, coba lagi nanti
        _pesanGagal = e.pesan;
        notifyListeners();
      }
    }
  }

  // Membuang antrean secara manual. Server mungkin sudah menerimanya,
  // sehingga pengguna diminta memeriksa riwayat pesanan.
  Future<void> batalkanSemua() async {
    for (final aksi in List.of(_antrean)) {
      if (!_sedangDikirim.containsKey(aksi.kunci)) await _buang(aksi);
    }
    notifyListeners();
  }

  void tutupPesanGagal() {
    _pesanGagal = null;
    notifyListeners();
  }

  // Dipanggil sebelum keranjang diubah: isi keranjang tidak boleh berubah
  // selama ada checkout yang belum terkirim.
  Future<void> pastikanKeranjangBebas() async {
    await _siap;
    if (adaCheckout) await sinkronkan();
    if (adaCheckout) throw KeranjangTerkunciException();
  }

  // Satu kunci hanya boleh punya satu permintaan berjalan.
  Future<RincianPesanan> _kirimSekali(AksiTertunda aksi) =>
      _sedangDikirim[aksi.kunci] ??= _kirim(aksi).whenComplete(() {
        _sedangDikirim.remove(aksi.kunci);
      });

  Future<RincianPesanan> _kirim(AksiTertunda aksi) async {
    try {
      final d = aksi.data;
      final hasil = await _api.checkout(
        kunciIdempoten: aksi.kunci,
        // Antrean versi lama belum menyimpan kota; server akan menolaknya (422).
        kotaId: (d['kota_id'] as num?)?.toInt() ?? 0,
        kurirId: d['kurir_id'] as int,
        metodePembayaranId: d['metode_pembayaran_id'] as int,
        namaPenerima: d['nama_penerima'] as String,
        alamatPenerima: d['alamat_penerima'] as String,
        latPenerima: (d['lat_penerima'] as num?)?.toDouble(),
        lngPenerima: (d['lng_penerima'] as num?)?.toDouble(),
      );
      await _buang(aksi);
      saatTerkirim?.call();
      notifyListeners();
      return hasil;
    } on GalatApi catch (e) {
      // Ditolak server (422/409/404): mengulang tidak akan mengubah hasil.
      if (!e.bisaDicobaLagi) {
        await _buang(aksi);
        notifyListeners();
      }
      rethrow;
    }
  }

  Future<void> _pulihkan() async {
    final teks = await _lokal.baca(_kunciSimpan);
    if (teks == null) return;
    // Antrean versi lama (konfirmasi/bukti transfer) dibuang: endpointnya sudah tidak ada
    _antrean.addAll((jsonDecode(teks) as List)
        .map((j) => AksiTertunda.fromJson(j as Map<String, dynamic>))
        .where((a) => a.jenis == AksiTertunda.checkout));
    await _simpan();
    _aturPewaktu();
    notifyListeners();
    unawaited(Future(sinkronkan));
  }

  Future<void> _buang(AksiTertunda aksi) async {
    _antrean.remove(aksi);
    await _simpan();
  }

  Future<void> _simpan() async {
    await _lokal.tulis(
        _kunciSimpan, jsonEncode(_antrean.map((a) => a.toJson()).toList()));
    _aturPewaktu();
  }

  void _aturPewaktu() {
    if (_antrean.isEmpty) {
      _pewaktu?.cancel();
      _pewaktu = null;
    } else {
      _pewaktu ??= Timer.periodic(jedaCobaUlang, (_) => sinkronkan());
    }
  }

  @override
  void dispose() {
    _pewaktu?.cancel();
    super.dispose();
  }
}
