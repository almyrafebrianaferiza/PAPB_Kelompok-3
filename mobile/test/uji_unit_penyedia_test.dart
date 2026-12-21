// Unit test provider dengan repositori palsu (tanpa server, tanpa UI):
// flutter test test/uji_unit_penyedia_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:zenvora_mobile/enums/keadaan_muat.dart';
import 'package:zenvora_mobile/exceptions/galat_api.dart';
import 'package:zenvora_mobile/models/produk.dart';
import 'package:zenvora_mobile/providers/penyedia_antrean.dart';
import 'package:zenvora_mobile/providers/penyedia_checkout.dart';
import 'package:zenvora_mobile/providers/penyedia_katalog.dart';
import 'package:zenvora_mobile/providers/penyedia_keranjang.dart';
import 'package:zenvora_mobile/providers/penyedia_pesanan.dart';
import 'package:zenvora_mobile/services/penyimpanan_lokal.dart';

import 'palsu/repositori_palsu.dart';

void main() {
  late RepositoriPalsu repo;

  setUp(() => repo = RepositoriPalsu());

  group('PenyediaKatalog', () {
    test('memuat produk lalu berstatus berhasil', () async {
      final katalog = PenyediaKatalog(repo);
      await katalog.muatData(ulang: true);

      expect(katalog.keadaan, KeadaanMuat.berhasil);
      expect(katalog.daftarProduk, hasLength(5));
    });

    test('filter kategori dan pencarian diteruskan ke repositori', () async {
      final katalog = PenyediaKatalog(repo)..aturKategori('laptop');
      await katalog.muatData(ulang: true);
      expect(katalog.daftarProduk.map((p) => p.nama), ['ASUS Vivobook 14']);

      katalog
        ..aturKategori(null)
        ..aturPencarian('xiaomi');
      await katalog.muatData(ulang: true);
      expect(katalog.daftarProduk.single.merek, 'Xiaomi');
    });

    test('hasil kosong berstatus kosong', () async {
      final katalog = PenyediaKatalog(repo)..aturPencarian('tidak-ada');
      await katalog.muatData(ulang: true);

      expect(katalog.keadaan, KeadaanMuat.kosong);
    });

    test('memuat halaman berikutnya bila halaman pertama penuh', () async {
      repo.produk
        ..clear()
        ..addAll([
          for (var i = 1; i <= 15; i++)
            {
              'id': i,
              'nama': 'Produk $i',
              'kategori': 'gadget',
              'harga': 1000,
              'stok': 1,
            }
        ]);
      final katalog = PenyediaKatalog(repo);
      await katalog.muatData(ulang: true);
      expect(katalog.daftarProduk, hasLength(10));
      expect(katalog.adaHalamanBerikutnya, isTrue);

      await katalog.muatHalamanBerikutnya();
      expect(katalog.daftarProduk, hasLength(15));
      expect(katalog.adaHalamanBerikutnya, isFalse);
    });

    test('offline tanpa salinan menampilkan galat', () async {
      repo.putus = true;
      final katalog = PenyediaKatalog(repo);
      await katalog.muatData(ulang: true);

      expect(katalog.keadaan, KeadaanMuat.galat);
      expect(katalog.galat, isA<SambunganGagalException>());
    });

    test('offline dengan salinan tetap menampilkan salinan', () async {
      repo
        ..putus = true
        ..salinanProduk = [
          Produk.fromJson({
            'id': 9,
            'nama': 'Dari HP',
            'kategori': 'gadget',
            'harga': 1,
            'stok': 1
          })
        ];
      final katalog = PenyediaKatalog(repo);
      await katalog.muatData(ulang: true);

      expect(katalog.keadaan, KeadaanMuat.berhasil);
      expect(katalog.daftarProduk.single.nama, 'Dari HP');
    });
  });

  group('PenyediaKeranjang', () {
    test('tambah, ubah, dan hapus memperbarui total', () async {
      final keranjang = PenyediaKeranjang(repo);
      await keranjang.tambah(1, 2);
      expect(keranjang.totalItem, 2);

      final idItem = keranjang.keranjang!.item.single.id;
      await keranjang.ubah(idItem, 3);
      expect(keranjang.totalItem, 3);

      await keranjang.hapus(idItem);
      expect(keranjang.totalItem, 0);
    });

    test('melebihi stok dilempar sebagai galat validasi', () async {
      final keranjang = PenyediaKeranjang(repo);

      expect(() => keranjang.tambah(1, 99), throwsA(isA<ValidasiException>()));
    });
  });

  group('PenyediaCheckout', () {
    test('memuat metode pembayaran dan kota, lalu kurir sesuai kota', () async {
      final checkout = PenyediaCheckout(repo);
      await checkout.muatOpsi();

      expect(checkout.sudahDimuat, isTrue);
      expect(checkout.daftarKurir, isEmpty);
      expect(checkout.daftarMetode.map((m) => m.kode), ['midtrans']);

      await checkout.muatKurirKota(checkout.daftarKota.first);
      expect(checkout.daftarKurir, isNotEmpty);
    });
  });

  group('PenyediaAntrean (checkout idempoten)', () {
    test('checkout membuat tepat satu pesanan dan mengosongkan keranjang',
        () async {
      await repo.tambahKeranjang(1, 1);
      final antrean = PenyediaAntrean(repo, PenyimpananMemori(),
          jedaCobaUlang: const Duration(hours: 1));
      addTearDown(antrean.dispose);

      final hasil = await Future.wait([
        for (var i = 0; i < 2; i++)
          antrean.checkout(
            kotaId: 1,
            kurirId: 1,
            metodePembayaranId: 1,
            namaPenerima: 'Ahmad',
            alamatPenerima: 'Malang',
          ),
      ]);

      expect(hasil.map((p) => p!.id).toSet(), hasLength(1));
      expect(repo.pesanan, hasLength(1));
      expect(repo.keranjang, isEmpty);
      expect(repo.produk.first['stok'], 4);
    });

    test('offline: checkout disimpan di antrean lalu terkirim saat online',
        () async {
      await repo.tambahKeranjang(1, 1);
      final antrean = PenyediaAntrean(repo, PenyimpananMemori(),
          jedaCobaUlang: const Duration(hours: 1));
      addTearDown(antrean.dispose);

      repo.putus = true;
      final hasil = await antrean.checkout(
          kotaId: 1,
          kurirId: 1,
          metodePembayaranId: 1,
          namaPenerima: 'A',
          alamatPenerima: 'B');
      expect(hasil, isNull);
      expect(antrean.adaCheckout, isTrue);

      repo.putus = false;
      await antrean.sinkronkan();
      expect(antrean.adaCheckout, isFalse);
      expect(repo.pesanan, hasLength(1));
    });
  });

  group('PenyediaPesanan', () {
    test('riwayat terbaru lebih dulu', () async {
      repo
        ..tambahPesanan(status: 'selesai')
        ..tambahPesanan();
      final pesanan = PenyediaPesanan(repo);
      await pesanan.muat();

      expect(pesanan.daftar.map((p) => p.id), [2, 1]);
    });

    test('pembeli membatalkan pesanan yang belum dibayar', () async {
      repo.tambahPesanan();
      final pesanan = PenyediaPesanan(repo);
      await pesanan.muat();

      final hasil = await pesanan.ubahStatus(1, 'dibatalkan');
      expect(hasil.status, 'dibatalkan');
      expect(pesanan.daftar.single.status, 'dibatalkan');
    });

    test('menandai selesai sebelum dikirim ditolak (409)', () async {
      repo.tambahPesanan();
      final pesanan = PenyediaPesanan(repo);

      expect(() => pesanan.ubahStatus(1, 'selesai'),
          throwsA(isA<BentrokException>()));
    });

    test('rincian disimpan di cache sampai dihapus', () async {
      repo.tambahPesanan();
      final pesanan = PenyediaPesanan(repo);
      await pesanan.rincian(1);
      await pesanan.rincian(1);
      expect(repo.panggilan.where((p) => p == 'rincianPesanan'), hasLength(1));

      pesanan.hapusCache(1);
      await pesanan.rincian(1);
      expect(repo.panggilan.where((p) => p == 'rincianPesanan'), hasLength(2));
    });
  });
}
