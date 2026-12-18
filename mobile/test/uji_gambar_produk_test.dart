import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenvora_mobile/config/konfigurasi.dart';
import 'package:zenvora_mobile/widgets/gambar_produk.dart';

void main() {
  group('GambarProduk & normalisasiUrlGambar', () {
    test('normalisasiUrlGambar menyelaraskan host lokal ke alamatServer', () {
      final serverUri = Uri.parse(alamatServer);
      final hasil = normalisasiUrlGambar(
        'http://localhost:8000/media/storage/products/samsung.png',
      );
      expect(hasil, isNotNull);
      final hasilUri = Uri.parse(hasil!);
      expect(hasilUri.host, serverUri.host);
      expect(hasilUri.port, serverUri.port);
      expect(hasilUri.path, '/media/storage/products/samsung.png');
    });

    test('normalisasiUrlGambar mempertahankan URL eksternal non-lokal', () {
      const eksternal = 'https://cdn.example.com/produk/tv.png';
      expect(normalisasiUrlGambar(eksternal), eksternal);
      expect(normalisasiUrlGambar(null), isNull);
      expect(normalisasiUrlGambar('   '), isNull);
    });

    testWidgets('menampilkan ikon fallback saat gambarUrl null',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 160,
              height: 130,
              child: GambarProduk(gambarUrl: null),
            ),
          ),
        ),
      );
      expect(find.byIcon(Icons.devices_other), findsOneWidget);
    });

    testWidgets('menampilkan fallback error saat Image.network gagal dimuat',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 160,
              height: 130,
              child: GambarProduk(
                gambarUrl:
                    'http://127.0.0.1:8000/media/storage/products/tidak-ada.png',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
      expect(find.text('Gambar gagal dimuat'), findsOneWidget);
    });
  });
}
