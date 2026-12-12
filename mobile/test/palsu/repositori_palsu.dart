// Repositori palsu: meniru perilaku backend Zenvorā sepenuhnya di memori
// (stok, keranjang, checkout idempoten, transisi status pesanan) sehingga
// unit & widget test berjalan cepat tanpa server dan hasilnya selalu sama.
import 'package:flutter/foundation.dart';
import 'package:zenvora_mobile/exceptions/galat_api.dart';
import 'package:zenvora_mobile/models/item_keranjang.dart';
import 'package:zenvora_mobile/models/keranjang.dart';
import 'package:zenvora_mobile/models/kurir.dart';
import 'package:zenvora_mobile/models/metode_pembayaran.dart';
import 'package:zenvora_mobile/models/produk.dart';
import 'package:zenvora_mobile/models/rincian_pesanan.dart';
import 'package:zenvora_mobile/models/ringkasan_pesanan.dart';
import 'package:zenvora_mobile/services/repositori_toko.dart';

class RepositoriPalsu implements RepositoriToko {
  RepositoriPalsu({List<Map<String, dynamic>>? produk})
      : produk = produk ?? produkContoh();

  final List<Map<String, dynamic>> produk;
  final List<Map<String, dynamic>> keranjang = [];
  final List<Map<String, dynamic>> pesanan = [];
  final Map<String, int> _kunciCheckout = {};

  // Catatan panggilan, untuk memastikan apa yang dikirim provider
  final List<String> panggilan = [];

  // true: setiap panggilan gagal seperti jaringan terputus
  bool putus = false;
  // Diisi tes: dilempar sekali pada panggilan berikutnya
  GalatApi? galatBerikutnya;

  // Salinan lokal (offline-first); null = belum pernah tersimpan
  List<Produk>? salinanProduk;
  Keranjang? salinanKeranjang;
  List<RingkasanPesanan>? salinanRiwayat;

  @override
  final ValueNotifier<bool> offline = ValueNotifier(false);

  Future<T> _jalankan<T>(String nama, T Function() aksi) async {
    panggilan.add(nama);
    await Future<void>.delayed(Duration.zero);
    if (putus) {
      offline.value = true;
      throw SambunganGagalException();
    }
    offline.value = false;
    final galat = galatBerikutnya;
    if (galat != null) {
      galatBerikutnya = null;
      throw galat;
    }
    return aksi();
  }

  static List<Map<String, dynamic>> produkContoh() => [
        _produk(1, 'Samsung Galaxy A55', 'Samsung', 'gadget', 5499000, 5),
        _produk(2, 'Xiaomi Redmi Note 13', 'Xiaomi', 'gadget', 3299000, 7),
        _produk(3, 'Apple iPhone 15', 'Apple', 'gadget', 13999000, 0),
        _produk(4, 'ASUS Vivobook 14', 'ASUS', 'laptop', 7999000, 3),
        _produk(5, 'LG 24" Full HD', 'LG', 'monitor', 1599000, 4),
      ];

  static Map<String, dynamic> _produk(int id, String nama, String merek,
          String kategori, int harga, int stok) =>
      {
        'id': id,
        'nama': nama,
        'merek': merek,
        'kategori': kategori,
        'harga': harga,
        'stok': stok,
        'tersedia': stok > 0,
        'berat_gram': 500,
        'garansi_bulan': 12,
      };

  Map<String, dynamic> _cariProduk(int id) => produk.firstWhere(
      (p) => p['id'] == id,
      orElse: () => throw TidakDitemukanException('Produk tidak ditemukan'));

  // ---- Salinan lokal ----

  @override
  Future<List<Produk>?> daftarProdukLokal({
    String? kategori,
    String? cari,
    int halaman = 1,
    int perHalaman = 10,
  }) async =>
      salinanProduk;

  @override
  Future<Keranjang?> keranjangLokal() async => salinanKeranjang;

  @override
  Future<List<RingkasanPesanan>?> riwayatPesananLokal() async => salinanRiwayat;

  // ---- Katalog ----

  @override
  Future<List<Produk>> daftarProduk({
    String? kategori,
    String? cari,
    int halaman = 1,
    int perHalaman = 10,
  }) =>
      _jalankan('daftarProduk', () {
        final hasil = produk.where((p) {
          final cocokKategori = kategori == null || p['kategori'] == kategori;
          final cocokCari = cari == null ||
              (p['nama'] as String).toLowerCase().contains(cari.toLowerCase());
          return cocokKategori && cocokCari;
        }).toList();
        return hasil
            .skip((halaman - 1) * perHalaman)
            .take(perHalaman)
            .map(Produk.fromJson)
            .toList();
      });

  @override
  Future<Produk> rincianProduk(int id) =>
      _jalankan('rincianProduk', () => Produk.fromJson(_cariProduk(id)));

  // ---- Keranjang ----

  Map<String, dynamic> _jsonItem(Map<String, dynamic> k) {
    final p = _cariProduk(k['produk_id'] as int);
    return {
      'id': k['id'],
      'produk_id': p['id'],
      'nama': p['nama'],
      'merek': p['merek'],
      'harga_satuan': p['harga'],
      'jumlah': k['jumlah'],
      'berat_gram_satuan': p['berat_gram'],
      'subtotal_item': (p['harga'] as int) * (k['jumlah'] as int),
      'stok': p['stok'],
      'tersedia': p['tersedia'],
    };
  }

  Keranjang _keranjangSekarang() {
    final item = keranjang.map(_jsonItem).toList();
    return Keranjang.fromJson({
      'item': item,
      'total_jumlah': item.fold<int>(0, (a, i) => a + (i['jumlah'] as int)),
      'subtotal': item.fold<int>(0, (a, i) => a + (i['subtotal_item'] as int)),
    });
  }

  @override
  Future<Keranjang> ambilKeranjang() =>
      _jalankan('ambilKeranjang', _keranjangSekarang);

  @override
  Future<ItemKeranjang> tambahKeranjang(int produkId, int jumlah) =>
      _jalankan('tambahKeranjang', () {
        final p = _cariProduk(produkId);
        final ada =
            keranjang.where((k) => k['produk_id'] == produkId).firstOrNull;
        final total = (ada?['jumlah'] as int? ?? 0) + jumlah;
        if (total > (p['stok'] as int)) {
          throw ValidasiException('Stok tidak mencukupi', {
            'jumlah': ['Stok tersisa ${p['stok']}']
          });
        }
        if (ada != null) {
          ada['jumlah'] = total;
          return ItemKeranjang.fromJson(_jsonItem(ada));
        }
        final baru = {
          'id': keranjang.length + 1,
          'produk_id': produkId,
          'jumlah': jumlah
        };
        keranjang.add(baru);
        return ItemKeranjang.fromJson(_jsonItem(baru));
      });

  @override
  Future<ItemKeranjang> ubahJumlahKeranjang(int id, int jumlah) =>
      _jalankan('ubahJumlahKeranjang', () {
        final k = keranjang.firstWhere((k) => k['id'] == id);
        k['jumlah'] = jumlah;
        return ItemKeranjang.fromJson(_jsonItem(k));
      });

  @override
  Future<void> hapusItemKeranjang(int id) => _jalankan(
      'hapusItemKeranjang', () => keranjang.removeWhere((k) => k['id'] == id));

  // ---- Checkout ----

  static const _kurir = {
    'id': 1,
    'nama': 'Zenvora Express',
    'wilayah': 'Malang Raya',
    'tarif_per_kg': 9000,
    'berat_kg_tertagih': 1,
    'ongkir': 9000,
  };

  @override
  Future<List<Kurir>> ambilKurir({int? kotaId}) =>
      _jalankan('ambilKurir', () => [Kurir.fromJson(_kurir)]);

  @override
  Future<List<Map<String, dynamic>>> ambilDaftarKota() => _jalankan(
      'ambilDaftarKota',
      () => [
            {'id': 255, 'nama': 'Kota Malang'}
          ]);

  static const metode = [
    {'id': 1, 'kode': 'tunai_di_tempat', 'nama': 'Bayar Tunai di Tempat'},
    {'id': 2, 'kode': 'transfer_manual', 'nama': 'Transfer Manual'},
  ];

  @override
  Future<List<MetodePembayaran>> ambilMetodePembayaran() => _jalankan(
      'ambilMetodePembayaran',
      () => metode.map(MetodePembayaran.fromJson).toList());

  @override
  Future<RincianPesanan> checkout({
    required String kunciIdempoten,
    required int kurirId,
    required int metodePembayaranId,
    required String namaPenerima,
    required String alamatPenerima,
  }) =>
      _jalankan('checkout', () {
        // Kunci yang sama -> pesanan yang sama (perilaku idempoten server)
        final lama = _kunciCheckout[kunciIdempoten];
        if (lama != null) return _rincian(_cariPesanan(lama));
        if (keranjang.isEmpty) {
          throw ValidasiException('Keranjang kosong', const {});
        }
        final item = keranjang.map(_jsonItem).toList();
        final subtotal =
            item.fold<int>(0, (a, i) => a + (i['subtotal_item'] as int));
        final id = pesanan.length + 1;
        pesanan.add({
          'id': id,
          'nomor_pesanan': 'ZNV-UJI-${id.toString().padLeft(5, '0')}',
          'status': 'menunggu_pembayaran',
          'nama_penerima': namaPenerima,
          'alamat_penerima': alamatPenerima,
          'kurir': {'nama': _kurir['nama'], 'wilayah': _kurir['wilayah']},
          'metode_pembayaran':
              metode.firstWhere((m) => m['id'] == metodePembayaranId),
          'subtotal': subtotal,
          'ongkir': 9000,
          'total': subtotal + 9000,
          'item': [
            for (final i in item)
              {
                'id': i['id'],
                'produk_id': i['produk_id'],
                'nama_produk': i['nama'],
                'harga_satuan': i['harga_satuan'],
                'jumlah': i['jumlah'],
                'subtotal_item': i['subtotal_item'],
                'nomor_seri': ['SN-UJI-${i['produk_id']}'],
              }
          ],
          'dibuat_pada': '2026-12-12T08:00:00Z',
        });
        for (final k in keranjang) {
          final p = _cariProduk(k['produk_id'] as int);
          p['stok'] = (p['stok'] as int) - (k['jumlah'] as int);
        }
        keranjang.clear();
        _kunciCheckout[kunciIdempoten] = id;
        return _rincian(pesanan.last);
      });

  @override
  Future<String> geocodingBalik(double lat, double lon) =>
      _jalankan('geocodingBalik', () => 'Jl. Uji No. 1, Kota Malang');

  // ---- Pesanan ----

  static const _transisi = {
    'menunggu_pembayaran': ['menunggu_konfirmasi', 'dibatalkan'],
    'menunggu_konfirmasi': ['dibayar', 'dibatalkan'],
    'dibayar': ['diproses'],
    'diproses': ['dikirim'],
    'dikirim': ['selesai'],
  };

  Map<String, dynamic> _cariPesanan(int id) => pesanan.firstWhere(
      (p) => p['id'] == id,
      orElse: () => throw TidakDitemukanException('Pesanan tidak ditemukan'));

  static const rekening = {
    'bank': 'BCA',
    'nomor': '8720 1234 56',
    'atas_nama': 'PT Zenvora Digital Indonesia',
  };

  RincianPesanan _rincian(Map<String, dynamic> p) => RincianPesanan.fromJson({
        ...p,
        'status_berikutnya': _transisi[p['status']] ?? const [],
        'rekening_tujuan':
            (p['metode_pembayaran'] as Map)['kode'] == 'transfer_manual'
                ? rekening
                : null,
        'ada_bukti_bayar': buktiBayar.containsKey(p['id']),
      });

  // id pesanan -> isi foto bukti yang diterima "server"
  final Map<int, Uint8List> buktiBayar = {};

  // Pintasan untuk tes: membuat pesanan langsung dengan status tertentu
  RincianPesanan tambahPesanan({
    String status = 'menunggu_pembayaran',
    String metodeKode = 'transfer_manual',
    int total = 100000,
  }) {
    final id = pesanan.length + 1;
    pesanan.add({
      'id': id,
      'nomor_pesanan': 'ZNV-UJI-${id.toString().padLeft(5, '0')}',
      'status': status,
      'nama_penerima': 'Ahmad Fauzi',
      'alamat_penerima': 'Jl. Ijen No. 45, Malang',
      'kurir': {'nama': 'Zenvora Express', 'wilayah': 'Malang Raya'},
      'metode_pembayaran': metode.firstWhere((m) => m['kode'] == metodeKode),
      'subtotal': total - 9000,
      'ongkir': 9000,
      'total': total,
      'item': [
        {
          'id': id,
          'produk_id': 1,
          'nama_produk': 'Samsung Galaxy A55',
          'harga_satuan': total - 9000,
          'jumlah': 1,
          'subtotal_item': total - 9000,
          'nomor_seri': ['SN-UJI-$id'],
        }
      ],
      'dibuat_pada': '2026-12-12T08:00:00Z',
    });
    return _rincian(pesanan.last);
  }

  @override
  Future<List<RingkasanPesanan>> riwayatPesanan() => _jalankan(
      'riwayatPesanan',
      () => pesanan.reversed
          .map((p) => RingkasanPesanan.fromJson({
                'id': p['id'],
                'nomor_pesanan': p['nomor_pesanan'],
                'status': p['status'],
                'total': p['total'],
                'jumlah_barang': (p['item'] as List).length,
                'dibuat_pada': p['dibuat_pada'],
              }))
          .toList());

  @override
  Future<RincianPesanan> rincianPesanan(int id) =>
      _jalankan('rincianPesanan', () => _rincian(_cariPesanan(id)));

  @override
  Future<RincianPesanan> unggahBuktiBayar(
    int id,
    Uint8List isi,
    String namaFile, {
    String? kunciIdempoten,
  }) =>
      _jalankan('unggahBuktiBayar', () {
        final p = _cariPesanan(id);
        if ((p['metode_pembayaran'] as Map)['kode'] != 'transfer_manual') {
          throw ValidasiException('Bukti hanya untuk transfer', const {});
        }
        if (kunciIdempoten != null &&
            p['status'] == 'menunggu_konfirmasi' &&
            buktiBayar.containsKey(id)) {
          return _rincian(p);
        }
        if (p['status'] != 'menunggu_pembayaran') {
          throw BentrokException('Bukti tidak dapat diunggah');
        }
        buktiBayar[id] = isi;
        p['status'] = 'menunggu_konfirmasi';
        p['catatan_penolakan_bukti'] = null;
        return _rincian(p);
      });

  @override
  Future<Uint8List> ambilBuktiBayar(int id) => _jalankan('ambilBuktiBayar', () {
        final isi = buktiBayar[id];
        if (isi == null) throw TidakDitemukanException();
        return isi;
      });

  // token FCM -> platform yang didaftarkan aplikasi
  final Map<String, String> perangkat = {};

  @override
  Future<void> daftarkanPerangkat(String token, String platform) =>
      _jalankan('daftarkanPerangkat', () => perangkat[token] = platform);

  @override
  Future<RincianPesanan> ubahStatusPesanan(
    int id,
    String status, {
    String? kunciIdempoten,
  }) =>
      _jalankan('ubahStatusPesanan:$status', () {
        final p = _cariPesanan(id);
        // Sama seperti server: ulangan berkunci ke status yang sudah tercapai aman
        if (kunciIdempoten != null && p['status'] == status) return _rincian(p);
        // Sama seperti server: transfer dikonfirmasi lewat unggah bukti
        if (status == 'menunggu_konfirmasi' &&
            (p['metode_pembayaran'] as Map)['kode'] == 'transfer_manual') {
          throw ValidasiException('Unggah foto bukti transfer', const {
            'bukti': ['Bukti transfer wajib dilampirkan']
          });
        }
        if (!(_transisi[p['status']] ?? const []).contains(status)) {
          throw BentrokException(
              'Pesanan berstatus ${p['status']} tidak dapat dipindah ke $status');
        }
        p['status'] = status;
        return _rincian(p);
      });
}
