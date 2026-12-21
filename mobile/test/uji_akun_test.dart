// Halaman akun: profil, ubah nama/nomor HP, dan keluar.
// flutter test test/uji_akun_test.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zenvora_mobile/main.dart';
import 'package:zenvora_mobile/screens/akun_page.dart';
import 'package:zenvora_mobile/screens/masuk_page.dart';
import 'package:zenvora_mobile/screens/ubah_profil_page.dart';
import 'package:zenvora_mobile/services/layanan_api.dart';
import 'package:zenvora_mobile/services/penyimpanan_lokal.dart';
import 'package:zenvora_mobile/services/penyimpanan_token.dart';

import 'palsu/auth_palsu.dart';
import 'palsu/repositori_palsu.dart';

void main() {
  group('LayananApi.ubahProfil', () {
    test('mengirim PATCH /api/auth/saya dan menyimpan profil baru', () async {
      late http.Request diterima;
      final lokal = PenyimpananMemori();
      final klien = MockClient((r) async {
        diterima = r;
        return http.Response(
          jsonEncode({
            'status': 'sukses',
            'code': '200',
            'data': {
              'id': 1,
              'nama': 'Nama Baru',
              'email': 'a@b.test',
              'no_hp': '0811',
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final gudang = PenyimpananTokenMemori();
      await gudang.simpan('JWT-1');
      final api =
          LayananApi(lokal: lokal, penyimpananToken: gudang, klien: klien);
      await api.pulihkanSesi().catchError((_) => null);

      final hasil = await api.ubahProfil(nama: 'Nama Baru', noHp: '0811');

      expect(diterima.method, 'PATCH');
      expect(diterima.url.path, '/api/auth/saya');
      expect(jsonDecode(diterima.body), {'nama': 'Nama Baru', 'no_hp': '0811'});
      expect(diterima.headers['Authorization'], 'Bearer JWT-1');
      expect(hasil.nama, 'Nama Baru');
      expect(await lokal.baca('profil'), contains('Nama Baru'));
    });
  });

  group('Layar akun', () {
    Future<RepositoriAuthPalsu> bukaAkun(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.reset);

      final auth = RepositoriAuthPalsu(sesi: RepositoriAuthPalsu.pembeli());
      await tester.pumpWidget(susunAplikasi(
        RepositoriPalsu(),
        PenyimpananMemori(),
        repositoriAuth: auth,
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Akun'));
      await tester.pumpAndSettle();
      return auth;
    }

    testWidgets('menu Akun membuka halaman akun berisi profil',
        (tester) async {
      await bukaAkun(tester);

      expect(find.byType(AkunPage), findsOneWidget);
      expect(find.byKey(const Key('nama-akun')), findsOneWidget);
      expect(find.text('Pembeli Zenvora'), findsWidgets);
      expect(find.text(RepositoriAuthPalsu.email), findsWidgets);
      expect(find.text('Belum diisi'), findsOneWidget);
    });

    testWidgets('mengubah nama memperbarui halaman akun', (tester) async {
      final auth = await bukaAkun(tester);

      await tester.tap(find.byKey(const Key('tombol-ubah-profil')));
      await tester.pumpAndSettle();
      expect(find.byType(UbahProfilPage), findsOneWidget);

      await tester.enterText(
          find.byKey(const Key('isian-nama-profil')), 'Budi Santoso');
      await tester.enterText(
          find.byKey(const Key('isian-hp-profil')), '081234567890');
      await tester.tap(find.byKey(const Key('tombol-simpan-profil')));
      await tester.pumpAndSettle();

      expect(auth.panggilan, contains('ubahProfil'));
      expect(find.byType(UbahProfilPage), findsNothing);
      expect(find.text('Profil berhasil diperbarui'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('nama-akun'))).data,
        'Budi Santoso',
      );
      expect(find.text('081234567890'), findsOneWidget);
    });

    testWidgets('nama kosong ditolak tanpa menghubungi server',
        (tester) async {
      final auth = await bukaAkun(tester);

      await tester.tap(find.byKey(const Key('tombol-ubah-profil')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('isian-nama-profil')), '  ');
      await tester.tap(find.byKey(const Key('tombol-simpan-profil')));
      await tester.pumpAndSettle();

      expect(find.text('Nama wajib diisi'), findsOneWidget);
      expect(auth.panggilan, isNot(contains('ubahProfil')));
      expect(find.byType(UbahProfilPage), findsOneWidget);
    });

    testWidgets('keluar dari halaman akun kembali ke layar masuk',
        (tester) async {
      final auth = await bukaAkun(tester);

      await tester.tap(find.byKey(const Key('tombol-keluar-akun')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tombol-keluar-akun-ya')));
      await tester.pumpAndSettle();

      expect(auth.panggilan, contains('keluar'));
      expect(find.byType(AkunPage), findsNothing);
      expect(find.byType(MasukPage), findsOneWidget);
    });
  });
}
