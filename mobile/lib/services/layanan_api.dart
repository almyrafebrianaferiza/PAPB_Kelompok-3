import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/konfigurasi.dart';
import '../exceptions/galat_api.dart';
import '../models/pelanggan.dart';
import '../models/produk.dart';
import '../models/keranjang.dart';
import '../models/item_keranjang.dart';
import '../models/kurir.dart';
import '../models/metode_pembayaran.dart';
import '../models/rincian_pesanan.dart';
import '../models/ringkasan_pesanan.dart';
import 'penyimpanan_lokal.dart';
import 'penyimpanan_token.dart';
import 'repositori_auth.dart';
import 'repositori_toko.dart';

class LayananApi implements RepositoriToko, RepositoriAuth {
  // Tanpa [lokal], tidak ada salinan data (perilaku murni online).
  // Tanpa [penyimpananToken], token hanya hidup di memori.
  LayananApi({
    PenyimpananLokal? lokal,
    PenyimpananToken? penyimpananToken,
    http.Client? klien,
  })  : _lokal = lokal,
        _penyimpananToken = penyimpananToken,
        _klien = klien ?? http.Client();

  final PenyimpananLokal? _lokal;
  final PenyimpananToken? _penyimpananToken;
  final http.Client _klien;

  // Salinan token di memori agar penyimpanan aman tidak dibaca tiap permintaan
  String? _token;

  @override
  VoidCallback? saatSesiBerakhir;

  // Menyala bila permintaan terakhir tidak sampai ke server
  @override
  final ValueNotifier<bool> offline = ValueNotifier(false);

  // Satu-satunya tempat header dibentuk dan token dikirim
  Map<String, String> _header({String? kunciIdempoten}) => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
        if (kunciIdempoten != null) 'X-Kunci-Idempoten': kunciIdempoten,
      };

  Uri _uri(String jalur, [Map<String, dynamic>? query]) {
    final baseUrlClean = alamatServer.endsWith('/')
        ? alamatServer.substring(0, alamatServer.length - 1)
        : alamatServer;
    return Uri.parse('$baseUrlClean$jalur').replace(queryParameters: query);
  }

  // Fungsi pengiriman tunggal yang membungkus seluruh pemanggilan jaringan,
  // batas waktu (timeout), serta pemetaan 5 jenis galat
  // [publik]: permintaan masuk/daftar/keluar; 401 di sini bukan sesi berakhir.
  Future<dynamic> _kirim(
    Future<http.Response> Function() permintaan, {
    bool publik = false,
  }) async {
    http.Response respons;
    try {
      respons = await permintaan().timeout(batasWaktu);
    } on TimeoutException {
      offline.value = true;
      throw BatasWaktuException();
    } on SocketException {
      offline.value = true;
      throw SambunganGagalException();
    } on http.ClientException {
      offline.value = true;
      throw SambunganGagalException();
    }
    offline.value = false;

    Map<String, dynamic> badan;
    try {
      badan =
          jsonDecode(utf8.decode(respons.bodyBytes)) as Map<String, dynamic>;
    } on FormatException {
      throw ServerException();
    }

    final kode = int.tryParse('${badan['code']}') ?? respons.statusCode;
    if (badan['status'] == 'sukses') return badan['data'];

    final pesan = badan['message'] as String? ?? 'Terjadi kesalahan';
    switch (kode) {
      case 401:
        if (!publik) saatSesiBerakhir?.call();
        throw TidakTerautentikasiException(pesan);
      case 422:
        throw ValidasiException(pesan, _kePetaKolom(badan['errors']));
      case 409:
        throw BentrokException(pesan, badan['data']);
      case 404:
        throw TidakDitemukanException(pesan);
      default:
        throw ServerException();
    }
  }

  // ---- Salinan lokal ----

  Future<void> _simpanSalinan(Uri uri, dynamic data) async =>
      _lokal?.tulis('salinan:$uri', jsonEncode(data));

  Future<dynamic> _salinan(Uri uri) async {
    final teks = await _lokal?.baca('salinan:$uri');
    return teks == null ? null : jsonDecode(teks);
  }

  // GET lalu simpan hasilnya di perangkat
  Future<dynamic> _ambil(Uri uri) async {
    final data = await _kirim(() => _klien.get(uri, headers: _header()));
    await _simpanSalinan(uri, data);
    return data;
  }

  // Seperti _ambil, tetapi memakai salinan bila server tidak terjangkau
  Future<dynamic> _ambilAtauSalinan(Uri uri) async {
    try {
      return await _ambil(uri);
    } on GalatApi catch (e) {
      final salinan = e.bisaDicobaLagi ? await _salinan(uri) : null;
      if (salinan == null) rethrow;
      return salinan;
    }
  }

  List<T> _keDaftar<T>(dynamic d, T Function(Map<String, dynamic>) dari) =>
      (d as List).map((j) => dari(j as Map<String, dynamic>)).toList();

  Uri _uriProduk(String? kategori, String? cari, int halaman, int perHalaman) =>
      _uri('/produk', {
        if (kategori != null && kategori.isNotEmpty) 'kategori': kategori,
        if (cari != null && cari.isNotEmpty) 'cari': cari,
        'halaman': '$halaman',
        'per_halaman': '$perHalaman',
      });

  @override
  Future<List<Produk>?> daftarProdukLokal({
    String? kategori,
    String? cari,
    int halaman = 1,
    int perHalaman = 10,
  }) async {
    final d = await _salinan(_uriProduk(kategori, cari, halaman, perHalaman));
    return d == null ? null : _keDaftar(d, Produk.fromJson);
  }

  @override
  Future<Keranjang?> keranjangLokal() async {
    final d = await _salinan(_uri('/keranjang'));
    return d == null ? null : Keranjang.fromJson(d as Map<String, dynamic>);
  }

  @override
  Future<List<RingkasanPesanan>?> riwayatPesananLokal() async {
    final d = await _salinan(_uri('/pesanan'));
    return d == null ? null : _keDaftar(d, RingkasanPesanan.fromJson);
  }

  Map<String, List<String>> _kePetaKolom(dynamic errors) {
    if (errors is! Map<String, dynamic>) return {};
    return errors.map((k, v) => MapEntry(k, (v as List).cast<String>()));
  }

  // 1. GET /api/produk (Paginasi Lazy Load, Filter, Cari)
  @override
  Future<List<Produk>> daftarProduk({
    String? kategori,
    String? cari,
    int halaman = 1,
    int perHalaman = 10,
  }) =>
      _ambil(_uriProduk(kategori, cari, halaman, perHalaman))
          .then((d) => _keDaftar(d, Produk.fromJson));

  // 2. GET /api/produk/{id}
  @override
  Future<Produk> rincianProduk(int id) => _ambilAtauSalinan(_uri('/produk/$id'))
      .then((d) => Produk.fromJson(d as Map<String, dynamic>));

  // 3-5. Mutasi produk (POST/PUT/DELETE /api/produk) sengaja TIDAK disediakan
  // di klien mobile: hanya token admin/web admin yang boleh mengubah katalog.

  // 6. GET /api/keranjang
  @override
  Future<Keranjang> ambilKeranjang() => _ambil(_uri('/keranjang'))
      .then((d) => Keranjang.fromJson(d as Map<String, dynamic>));

  // 7. POST /api/keranjang
  @override
  Future<ItemKeranjang> tambahKeranjang(int produkId, int jumlah) =>
      _kirim(() => _klien.post(
            _uri('/keranjang'),
            headers: _header(),
            body: jsonEncode({'produk_id': produkId, 'jumlah': jumlah}),
          )).then((d) => ItemKeranjang.fromJson(d as Map<String, dynamic>));

  // 8. PUT /api/keranjang/{id}
  @override
  Future<ItemKeranjang> ubahJumlahKeranjang(int id, int jumlah) =>
      _kirim(() => _klien.put(
            _uri('/keranjang/$id'),
            headers: _header(),
            body: jsonEncode({'jumlah': jumlah}),
          )).then((d) => ItemKeranjang.fromJson(d as Map<String, dynamic>));

  // 9. DELETE /api/keranjang/{id}
  @override
  Future<void> hapusItemKeranjang(int id) =>
      _kirim(() => _klien.delete(_uri('/keranjang/$id'), headers: _header()));

  // 10. GET /api/kurir (Memuat estimasi ongkir dinamis dari berat keranjang & RajaOngkir)
  @override
  Future<List<Kurir>> ambilKurir({int? kotaId}) =>
      _ambilAtauSalinan(_uri('/kurir', {
        if (kotaId != null) 'kota_id': '$kotaId',
      })).then((d) => _keDaftar(d, Kurir.fromJson));

  // 10b. GET /api/kurir?opsi=kota (Daftar kota tujuan RajaOngkir)
  @override
  Future<List<Map<String, dynamic>>> ambilDaftarKota() =>
      _ambilAtauSalinan(_uri('/kurir', {'opsi': 'kota'}))
          .then((d) => (d as List).cast<Map<String, dynamic>>());

  // 11. POST /api/checkout (Menerima header X-Kunci-Idempoten)
  @override
  Future<RincianPesanan> checkout({
    required String kunciIdempoten,
    required int kurirId,
    required int metodePembayaranId,
    required String namaPenerima,
    required String alamatPenerima,
  }) async {
    final d = await _kirim(() => _klien.post(
          _uri('/checkout'),
          headers: _header(kunciIdempoten: kunciIdempoten),
          body: jsonEncode({
            'kurir_id': kurirId,
            'metode_pembayaran_id': metodePembayaranId,
            'nama_penerima': namaPenerima,
            'alamat_penerima': alamatPenerima,
          }),
        )) as Map<String, dynamic>;
    // Server sudah mengosongkan keranjang; salinan lamanya tidak berlaku lagi
    await _lokal?.hapus('salinan:${_uri('/keranjang')}');
    await _simpanSalinan(_uri('/pesanan/${d['id']}'), d);
    return RincianPesanan.fromJson(d);
  }

  // 12. GET /api/pesanan (Terbaru ke terlama)
  @override
  Future<List<RingkasanPesanan>> riwayatPesanan() => _ambil(_uri('/pesanan'))
      .then((d) => _keDaftar(d, RingkasanPesanan.fromJson));

  // 13. GET /api/pesanan/{id}
  @override
  Future<RincianPesanan> rincianPesanan(int id) =>
      _ambilAtauSalinan(_uri('/pesanan/$id'))
          .then((d) => RincianPesanan.fromJson(d as Map<String, dynamic>));

  // 14. PATCH /api/pesanan/{id}/status
  @override
  Future<RincianPesanan> ubahStatusPesanan(
    int id,
    String status, {
    String? kunciIdempoten,
  }) async {
    final d = await _kirim(() => _klien.patch(
          _uri('/pesanan/$id/status'),
          headers: _header(kunciIdempoten: kunciIdempoten),
          body: jsonEncode({'status': status}),
        )) as Map<String, dynamic>;
    await _simpanSalinan(_uri('/pesanan/$id'), d);
    return RincianPesanan.fromJson(d);
  }

  // 14b. POST /api/pesanan/{id}/bukti-bayar (multipart/form-data)
  @override
  Future<RincianPesanan> unggahBuktiBayar(
    int id,
    Uint8List isi,
    String namaFile, {
    String? kunciIdempoten,
  }) async {
    final d = await _kirim(() async {
      final permintaan =
          http.MultipartRequest('POST', _uri('/pesanan/$id/bukti-bayar'))
            // Content-Type multipart (beserta boundary) diisi oleh http
            ..headers.addAll(
                _header(kunciIdempoten: kunciIdempoten)..remove('Content-Type'))
            ..files.add(
                http.MultipartFile.fromBytes('bukti', isi, filename: namaFile));
      return http.Response.fromStream(await _klien.send(permintaan));
    }) as Map<String, dynamic>;
    await _simpanSalinan(_uri('/pesanan/$id'), d);
    return RincianPesanan.fromJson(d);
  }

  // 14c. GET /api/pesanan/{id}/bukti-bayar (gambar JPEG, butuh token)
  @override
  Future<Uint8List> ambilBuktiBayar(int id) async {
    final http.Response respons;
    try {
      respons = await _klien
          .get(_uri('/pesanan/$id/bukti-bayar'), headers: _header())
          .timeout(batasWaktu);
    } on TimeoutException {
      throw BatasWaktuException();
    } on SocketException {
      throw SambunganGagalException();
    } on http.ClientException {
      throw SambunganGagalException();
    }
    if (respons.statusCode == 404) throw TidakDitemukanException();
    if (respons.statusCode != 200) throw ServerException();
    return respons.bodyBytes;
  }

  // 17. POST /api/perangkat (token FCM untuk notifikasi push)
  @override
  Future<void> daftarkanPerangkat(String token, String platform) =>
      _kirim(() => _klien.post(
            _uri('/perangkat'),
            headers: _header(),
            body: jsonEncode({'token': token, 'platform': platform}),
          ));

  // ---- Akun pembeli (JWT) ----

  static const String _kunciProfil = 'profil';

  Future<Pelanggan> _terimaToken(dynamic data) async {
    final peta = data as Map<String, dynamic>;
    _token = peta['token'] as String;
    await _penyimpananToken?.simpan(_token!);
    final pelanggan =
        Pelanggan.fromJson(peta['pelanggan'] as Map<String, dynamic>);
    await _lokal?.tulis(_kunciProfil, jsonEncode(pelanggan.toJson()));
    return pelanggan;
  }

  // POST /api/auth/daftar
  @override
  Future<Pelanggan> daftar({
    required String nama,
    required String email,
    required String password,
    required String konfirmasi,
    String? noHp,
  }) async =>
      _terimaToken(await _kirim(
        () => _klien.post(
          _uri('/auth/daftar'),
          headers: _header(),
          body: jsonEncode({
            'nama': nama,
            'email': email,
            'password': password,
            'password_confirmation': konfirmasi,
            if (noHp != null && noHp.isNotEmpty) 'no_hp': noHp,
          }),
        ),
        publik: true,
      ));

  // POST /api/auth/masuk
  @override
  Future<Pelanggan> masuk(String email, String password) async =>
      _terimaToken(await _kirim(
        () => _klien.post(
          _uri('/auth/masuk'),
          headers: _header(),
          body: jsonEncode({'email': email, 'password': password}),
        ),
        publik: true,
      ));

  // GET /api/auth/saya. Tanpa sinyal: bila server tidak terjangkau, sesi tetap
  // dianggap sah memakai profil tersimpan (aplikasi bekerja offline-first).
  @override
  Future<Pelanggan?> pulihkanSesi() async {
    final tersimpan = await _penyimpananToken?.baca();
    if (tersimpan == null) return null;
    _token = tersimpan;

    try {
      final data = await _kirim(
        () => _klien.get(_uri('/auth/saya'), headers: _header()),
        publik: true,
      );
      final pelanggan = Pelanggan.fromJson(data as Map<String, dynamic>);
      await _lokal?.tulis(_kunciProfil, jsonEncode(pelanggan.toJson()));
      return pelanggan;
    } on TidakTerautentikasiException {
      await _hapusSesi();
      return null;
    } on GalatApi catch (e) {
      final teks = e.bisaDicobaLagi ? await _lokal?.baca(_kunciProfil) : null;
      if (teks == null) rethrow;
      return Pelanggan.fromJson(jsonDecode(teks) as Map<String, dynamic>);
    }
  }

  // POST /api/auth/keluar mencabut token di server (upaya terbaik; keluar
  // lokal tetap berjalan walau server tidak terjangkau).
  @override
  Future<void> keluar() async {
    if (_token != null) {
      try {
        await _kirim(
          () => _klien.post(_uri('/auth/keluar'), headers: _header()),
          publik: true,
        );
      } on GalatApi {
        // diabaikan: token tetap dihapus dari perangkat
      }
    }
    await _hapusSesi();
  }

  // Data per-akun dibuang agar tidak terlihat oleh pembeli berikutnya.
  Future<void> _hapusSesi() async {
    _token = null;
    await _penyimpananToken?.hapus();
    await _lokal?.hapus(_kunciProfil);
    await _lokal?.hapus('salinan:${_uri('/keranjang')}');
    await _lokal?.hapus('salinan:${_uri('/pesanan')}');
  }

  // 15. GET /api/metode-pembayaran
  @override
  Future<List<MetodePembayaran>> ambilMetodePembayaran() =>
      _ambilAtauSalinan(_uri('/metode-pembayaran'))
          .then((d) => _keDaftar(d, MetodePembayaran.fromJson));

  // 16. Reverse Geocoding via OpenStreetMap Nominatim (Deteksi Lokasi Otomatis)
  @override
  Future<String> geocodingBalik(double lat, double lon) async {
    final uri = Uri.parse(
      'https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lon&zoom=18&addressdetails=1',
    );
    try {
      final respons = await http.get(
        uri,
        headers: {
          'User-Agent': 'ZenvoraMobileApp/1.0 (academic-project)',
          'Accept-Language': 'id',
        },
      ).timeout(const Duration(seconds: 8));

      if (respons.statusCode != 200) {
        return 'Lat: $lat, Lon: $lon';
      }

      final data =
          jsonDecode(utf8.decode(respons.bodyBytes)) as Map<String, dynamic>;
      final address = data['address'] as Map<String, dynamic>? ?? {};

      final jalan =
          address['road'] ?? address['neighbourhood'] ?? address['suburb'];
      final kelurahan =
          address['village'] ?? address['suburb'] ?? address['quarter'];
      final kecamatan = address['city_district'] ??
          address['municipality'] ??
          address['district'];
      final kota = address['city'] ??
          address['town'] ??
          address['regency'] ??
          address['county'];
      final provinsi = address['state'];
      final kodePos = address['postcode'];

      final bagian = [
        if (jalan != null) jalan,
        if (kelurahan != null) kelurahan,
        if (kecamatan != null) 'Kec. $kecamatan',
        if (kota != null) kota,
        if (provinsi != null) provinsi,
        if (kodePos != null) kodePos,
      ];

      if (bagian.isEmpty) {
        return data['display_name'] as String? ?? 'Koordinat: $lat, $lon';
      }

      return bagian.join(', ');
    } catch (_) {
      return 'Koordinat: $lat, $lon';
    }
  }
}
