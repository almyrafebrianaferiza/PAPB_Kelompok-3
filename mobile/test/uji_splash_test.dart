// Layar pembuka: animasi logo singkat lalu berlanjut ke layar awal.
// flutter test test/uji_splash_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenvora_mobile/main.dart';
import 'package:zenvora_mobile/screens/katalog_page.dart';
import 'package:zenvora_mobile/screens/masuk_page.dart';
import 'package:zenvora_mobile/screens/splash_page.dart';
import 'package:zenvora_mobile/services/penyimpanan_lokal.dart';

import 'palsu/auth_palsu.dart';
import 'palsu/repositori_palsu.dart';

// Batas atas: cadangan mulai 400 ms + durasi animasi
const _waktuMaksimal = Duration(milliseconds: 400);

Future<void> _tungguAnimasi(WidgetTester tester) async {
  await tester.pump(_waktuMaksimal);
  await tester.pump(SplashPage.durasi);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('splash selesai dalam waktu singkat dan memberi tahu pemanggil',
      (tester) async {
    var selesai = false;
    await tester.pumpWidget(
      MaterialApp(home: SplashPage(saatSelesai: () => selesai = true)),
    );

    expect(find.bySemanticsLabel('Zenvora'), findsOneWidget);
    expect(selesai, isFalse);

    await _tungguAnimasi(tester);

    expect(selesai, isTrue);
    expect(SplashPage.durasi.inMilliseconds, lessThanOrEqualTo(1500));
  });

  testWidgets('splash tampil dulu meski sesi cepat pulih, lalu ke layar masuk',
      (tester) async {
    await tester.pumpWidget(susunAplikasi(
      RepositoriPalsu(),
      PenyimpananMemori(),
      repositoriAuth: RepositoriAuthPalsu(),
      tampilkanSplash: true,
    ));
    await tester.pump();

    expect(find.byType(SplashPage), findsOneWidget);
    expect(find.byType(MasukPage), findsNothing);

    await _tungguAnimasi(tester);

    expect(find.byType(SplashPage), findsNothing);
    expect(find.byType(MasukPage), findsOneWidget);
  });

  testWidgets('splash berlanjut ke katalog bila sesi tersimpan',
      (tester) async {
    await tester.pumpWidget(susunAplikasi(
      RepositoriPalsu(),
      PenyimpananMemori(),
      repositoriAuth:
          RepositoriAuthPalsu(sesi: RepositoriAuthPalsu.pembeli()),
      tampilkanSplash: true,
    ));
    await _tungguAnimasi(tester);

    expect(find.byType(SplashPage), findsNothing);
    expect(find.byType(KatalogPage), findsOneWidget);
  });

  testWidgets('tanpa splash, penjaga sesi langsung ke layar masuk',
      (tester) async {
    await tester.pumpWidget(susunAplikasi(
      RepositoriPalsu(),
      PenyimpananMemori(),
      repositoriAuth: RepositoriAuthPalsu(),
    ));
    await tester.pumpAndSettle();

    expect(find.byType(SplashPage), findsNothing);
    expect(find.byType(MasukPage), findsOneWidget);
  });
}
