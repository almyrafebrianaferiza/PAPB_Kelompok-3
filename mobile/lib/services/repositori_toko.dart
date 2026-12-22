import 'package:flutter/foundation.dart';

import '../models/data_lacak.dart';
import '../models/item_keranjang.dart';
import '../models/keranjang.dart';
import '../models/kota_tujuan.dart';
import '../models/kurir.dart';
import '../models/metode_pembayaran.dart';
import '../models/produk.dart';
import '../models/rincian_pesanan.dart';
import '../models/ringkasan_pesanan.dart';

// Kontrak sumber data toko. Provider hanya mengenal kontrak ini, sehingga
// aplikasi memakai LayananApi (HTTP sungguhan) sementara unit/widget test
// memakai repositori palsu di memori tanpa server.
abstract interface class RepositoriToko {
  // Menyala bila permintaan terakhir tidak sampai ke server
  ValueNotifier<bool> get offline;

  // ---- Salinan di perangkat (offline-first); null bila belum pernah ada ----
  Future<List<Produk>?> daftarProdukLokal({
    String? kategori,
    String? cari,
    int halaman = 1,
    int perHalaman = 10,
  });
  Future<Keranjang?> keranjangLokal();
  Future<List<RingkasanPesanan>?> riwayatPesananLokal();

  // ---- Katalog ----
  Future<List<Produk>> daftarProduk({
    String? kategori,
    String? cari,
    int halaman = 1,
    int perHalaman = 10,
  });
  Future<Produk> rincianProduk(int id);

  // ---- Keranjang ----
  Future<Keranjang> ambilKeranjang();
  Future<ItemKeranjang> tambahKeranjang(int produkId, int jumlah);
  Future<ItemKeranjang> ubahJumlahKeranjang(int id, int jumlah);
  Future<void> hapusItemKeranjang(int id);

  // ---- Checkout ----
  Future<List<Kurir>> ambilKurir({int? kotaId});
  Future<List<KotaTujuan>> ambilDaftarKota();
  Future<List<MetodePembayaran>> ambilMetodePembayaran();
  Future<RincianPesanan> checkout({
    required String kunciIdempoten,
    required int kotaId,
    required int kurirId,
    required int metodePembayaranId,
    required String namaPenerima,
    required String alamatPenerima,
    // Titik dari peta (opsional); dikirim berpasangan.
    double? latPenerima,
    double? lngPenerima,
  });
  Future<String> geocodingBalik(double lat, double lon);

  // ---- Pesanan ----
  Future<List<RingkasanPesanan>> riwayatPesanan();
  Future<RincianPesanan> rincianPesanan(int id);
  // Simulasi perjalanan kurir (bukan GPS nyata)
  Future<DataLacak> lacakPesanan(int id);
  Future<RincianPesanan> ubahStatusPesanan(
    int id,
    String status, {
    String? kunciIdempoten,
  });

  // Membuat/mengambil transaksi Midtrans; mengembalikan URL halaman bayar
  Future<String> bayarPesanan(int id);

  // ---- Notifikasi ----
  // Token FCM perangkat ini, agar server tahu ke mana notifikasi dikirim
  Future<void> daftarkanPerangkat(String token, String platform);
}
