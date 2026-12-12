import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zenvora_mobile/models/produk.dart';
import 'package:zenvora_mobile/screens/halaman_favorit.dart';
import 'package:zenvora_mobile/services/layanan_api.dart';
import 'package:zenvora_mobile/services/layanan_favorit.dart';
import 'package:zenvora_mobile/widgets/kartu_produk.dart';

class _LayananApiUji extends LayananApi {
  final Produk produk;

  _LayananApiUji(this.produk);

  @override
  Future<Produk> rincianProduk(int id) async => produk;
}

Produk _produkUji() => Produk(
      id: 1,
      nama: 'Produk Uji',
      merek: 'Merek',
      harga: 100000,
      kategori: 'gadget',
      stok: 2,
      tersedia: true,
      beratGram: 100,
      garansiBulan: 12,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('favorit produk tersimpan dan dapat dihapus', () async {
    SharedPreferences.setMockInitialValues({});
    const layanan = LayananFavorit();

    await layanan.aturFavorit(7, true);
    await layanan.aturFavorit(3, true);
    expect(await layanan.ambilFavorit(), {3, 7});

    await layanan.aturFavorit(7, false);
    expect(await layanan.ambilFavorit(), {3});
  });

  testWidgets('tombol hati tidak membuka detail produk', (tester) async {
    var jumlahKetukanProduk = 0;
    var jumlahKetukanFavorit = 0;
    final produk = _produkUji();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 180,
              height: 300,
              child: KartuProduk(
                produk: produk,
                disukai: false,
                saatDiketuk: () => jumlahKetukanProduk++,
                saatFavoritDiketuk: () => jumlahKetukanFavorit++,
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Tambah ke Favorit'));
    expect(jumlahKetukanFavorit, 1);
    expect(jumlahKetukanProduk, 0);
  });

  testWidgets('halaman favorit memuat produk dan menghapus favorit', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'produk_favorit': ['1'],
    });
    final produk = _produkUji();
    const layananFavorit = LayananFavorit();

    await tester.pumpWidget(
      MaterialApp(
        home: HalamanFavorit(
          layananApi: _LayananApiUji(produk),
          layananFavorit: layananFavorit,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Produk Uji'), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus dari Favorit'));
    await tester.pumpAndSettle();
    expect(find.text('Belum Ada Produk Favorit'), findsOneWidget);
    expect(await layananFavorit.ambilFavorit(), isEmpty);
  });
}
