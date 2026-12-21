// Akun pembeli (JWT): LayananApi dengan server tiruan, PenyediaAuth, dan
// penjaga sesi di layar. flutter test test/uji_auth_test.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zenvora_mobile/exceptions/galat_api.dart';
import 'package:zenvora_mobile/main.dart';
import 'package:zenvora_mobile/providers/penyedia_auth.dart';
import 'package:zenvora_mobile/screens/masuk_page.dart';
import 'package:zenvora_mobile/services/layanan_api.dart';
import 'package:zenvora_mobile/services/penyimpanan_lokal.dart';
import 'package:zenvora_mobile/services/penyimpanan_token.dart';

import 'palsu/auth_palsu.dart';
import 'palsu/repositori_palsu.dart';

http.Response _json(int kode, Map<String, dynamic> badan) =>
    http.Response(jsonEncode(badan), kode,
        headers: {'content-type': 'application/json'});

http.Response _sukses(dynamic data, [int kode = 200]) =>
    _json(kode, {'status': 'sukses', 'code': '$kode', 'data': data});

http.Response _gagal(int kode, String pesan, [Map<String, dynamic>? errors]) =>
    _json(kode, {
      'status': 'gagal',
      'code': '$kode',
      'message': pesan,
      if (errors != null) 'errors': errors,
    });

const _profil = {'id': 1, 'nama': 'Pembeli Zenvora', 'email': 'a@b.test'};

void main() {
  group('LayananApi: token', () {
    late PenyimpananTokenMemori gudang;
    late List<http.Request> diterima;
    late bool tokenBerlaku;

    LayananApi buat({PenyimpananLokal? lokal}) {
      diterima = [];
      gudang = PenyimpananTokenMemori();
      tokenBerlaku = true;
      final klien = MockClient((r) async {
        diterima.add(r);
        switch (r.url.path) {
          case '/api/auth/masuk':
            return _sukses({'token': 'JWT-1', 'pelanggan': _profil});
          case '/api/auth/saya':
            return tokenBerlaku
                ? _sukses(_profil)
                : _gagal(401, 'Token tidak valid atau sudah kedaluwarsa');
          case '/api/auth/keluar':
            return _sukses(null);
          default:
            return tokenBerlaku
                ? _sukses({'item': [], 'total_harga': 0, 'total_jumlah': 0})
                : _gagal(401, 'Token tidak valid atau sudah kedaluwarsa');
        }
      });
      return LayananApi(lokal: lokal, penyimpananToken: gudang, klien: klien);
    }

    test('masuk menyimpan token dan menyertakannya di permintaan berikutnya',
        () async {
      final api = buat();
      expect(await api.masuk('a@b.test', 'rahasia123'), isNotNull);

      expect(await gudang.baca(), 'JWT-1');
      await api.ambilKeranjang();
      expect(diterima.last.headers['Authorization'], 'Bearer JWT-1');
    });

    test('permintaan sebelum masuk tidak membawa Authorization', () async {
      final api = buat();
      await api.ambilKeranjang();

      expect(diterima.single.headers.containsKey('Authorization'), isFalse);
    });

    test('gagal masuk (401) melempar galat tanpa memicu sesi berakhir',
        () async {
      final klien =
          MockClient((_) async => _gagal(401, 'Email atau kata sandi salah'));
      final api = LayananApi(klien: klien);
      var sesiBerakhir = false;
      api.saatSesiBerakhir = () => sesiBerakhir = true;

      await expectLater(api.masuk('a@b.test', 'salah'),
          throwsA(isA<TidakTerautentikasiException>()));
      expect(sesiBerakhir, isFalse);
    });

    test('401 pada permintaan biasa memicu sesi berakhir', () async {
      final api = buat();
      await api.masuk('a@b.test', 'rahasia123');
      var sesiBerakhir = false;
      api.saatSesiBerakhir = () => sesiBerakhir = true;
      tokenBerlaku = false;

      await expectLater(
          api.ambilKeranjang(), throwsA(isA<TidakTerautentikasiException>()));
      expect(sesiBerakhir, isTrue);
    });

    test('pulihkanSesi memakai token tersimpan', () async {
      final api = buat();
      await gudang.simpan('JWT-LAMA');

      final pelanggan = await api.pulihkanSesi();

      expect(pelanggan?.nama, 'Pembeli Zenvora');
      expect(diterima.single.headers['Authorization'], 'Bearer JWT-LAMA');
    });

    test('pulihkanSesi tanpa token mengembalikan null tanpa menghubungi server',
        () async {
      final api = buat();

      expect(await api.pulihkanSesi(), isNull);
      expect(diterima, isEmpty);
    });

    test('pulihkanSesi dengan token kedaluwarsa menghapus token', () async {
      final api = buat();
      await gudang.simpan('JWT-KEDALUWARSA');
      tokenBerlaku = false;

      expect(await api.pulihkanSesi(), isNull);
      expect(await gudang.baca(), isNull);
    });

    test('pulihkanSesi saat offline memakai profil tersimpan', () async {
      final lokal = PenyimpananMemori();
      final api = buat(lokal: lokal);
      await api.masuk('a@b.test', 'rahasia123');

      final offline = LayananApi(
        lokal: lokal,
        penyimpananToken: gudang,
        klien: MockClient((_) async => throw http.ClientException('putus')),
      );

      expect((await offline.pulihkanSesi())?.email, 'a@b.test');
    });

    test('keluar mencabut token di server lalu menghapus data lokal', () async {
      final lokal = PenyimpananMemori();
      final api = buat(lokal: lokal);
      await api.masuk('a@b.test', 'rahasia123');
      await api.ambilKeranjang();

      await api.keluar();

      expect(diterima.any((r) => r.url.path == '/api/auth/keluar'), isTrue);
      expect(await gudang.baca(), isNull);
      expect(await api.keranjangLokal(), isNull);
      expect(await lokal.baca('profil'), isNull);
    });
  });

  group('PenyediaAuth', () {
    test('tanpa sesi tersimpan menjadi belumMasuk', () async {
      final auth = PenyediaAuth(RepositoriAuthPalsu());
      await auth.pulihkanSesi();

      expect(auth.status, StatusAuth.belumMasuk);
    });

    test('dengan sesi tersimpan langsung masuk', () async {
      final auth = PenyediaAuth(
          RepositoriAuthPalsu(sesi: RepositoriAuthPalsu.pembeli()));
      await auth.pulihkanSesi();

      expect(auth.status, StatusAuth.masuk);
      expect(auth.pelanggan?.nama, 'Pembeli Zenvora');
    });

    test('masuk salah mengisi pesan dan tetap belumMasuk', () async {
      final auth = PenyediaAuth(RepositoriAuthPalsu());
      await auth.pulihkanSesi();

      final berhasil = await auth.masuk(RepositoriAuthPalsu.email, 'salah');

      expect(berhasil, isFalse);
      expect(auth.pesan, 'Email atau kata sandi salah');
      expect(auth.status, StatusAuth.belumMasuk);
    });

    test('daftar dengan email ganda menampilkan galat per kolom', () async {
      final auth = PenyediaAuth(RepositoriAuthPalsu());

      final berhasil = await auth.daftar(
        nama: 'Budi',
        email: RepositoriAuthPalsu.email,
        password: 'rahasia123',
        konfirmasi: 'rahasia123',
      );

      expect(berhasil, isFalse);
      expect(auth.errorKolom('email'), 'Email sudah terdaftar');
    });

    test('keluar mengosongkan sesi dan memanggil pembersih data', () async {
      final auth = PenyediaAuth(
          RepositoriAuthPalsu(sesi: RepositoriAuthPalsu.pembeli()));
      var dibersihkan = false;
      auth.saatKeluar = () async => dibersihkan = true;
      await auth.pulihkanSesi();

      await auth.keluar();

      expect(auth.status, StatusAuth.belumMasuk);
      expect(auth.pelanggan, isNull);
      expect(dibersihkan, isTrue);
    });

    test('sesi berakhir dari server mengeluarkan pembeli dengan pesan',
        () async {
      final repo = RepositoriAuthPalsu(sesi: RepositoriAuthPalsu.pembeli());
      final auth = PenyediaAuth(repo);
      await auth.pulihkanSesi();

      repo.saatSesiBerakhir!();
      await Future<void>.delayed(Duration.zero);

      expect(auth.status, StatusAuth.belumMasuk);
      expect(auth.pesan, contains('Sesi berakhir'));
    });
  });

  group('Layar: penjaga sesi', () {
    Future<RepositoriAuthPalsu> pasang(WidgetTester tester,
        {bool sudahMasuk = false}) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.reset);

      final auth = RepositoriAuthPalsu(
          sesi: sudahMasuk ? RepositoriAuthPalsu.pembeli() : null);
      await tester.pumpWidget(susunAplikasi(
        RepositoriPalsu(),
        PenyimpananMemori(),
        repositoriAuth: auth,
      ));
      await tester.pumpAndSettle();
      return auth;
    }

    Future<void> isi(WidgetTester tester, String kunci, String teks) async {
      await tester.enterText(find.byKey(Key(kunci)), teks);
    }

    testWidgets('belum masuk menampilkan layar masuk', (tester) async {
      await pasang(tester);

      expect(find.byType(MasukPage), findsOneWidget);
      expect(find.byKey(const Key('tombol-keluar')), findsNothing);
    });

    testWidgets('lupa kata sandi menampilkan petunjuk menghubungi admin',
        (tester) async {
      final auth = await pasang(tester);

      await tester.tap(find.byKey(const Key('tautan-lupa-sandi')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Hubungi admin toko'), findsOneWidget);
      await tester.tap(find.text('Mengerti'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Hubungi admin toko'), findsNothing);
      expect(auth.panggilan, isNot(contains('masuk')));
    });

    testWidgets('sesi tersimpan langsung menampilkan katalog', (tester) async {
      await pasang(tester, sudahMasuk: true);

      expect(find.byType(MasukPage), findsNothing);
      expect(find.byKey(const Key('tombol-keluar')), findsOneWidget);
    });

    testWidgets('isian kosong ditolak validasi tanpa menghubungi server',
        (tester) async {
      final auth = await pasang(tester);

      await tester.tap(find.byKey(const Key('tombol-masuk')));
      await tester.pumpAndSettle();

      expect(find.text('Email wajib diisi'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi'), findsOneWidget);
      expect(auth.panggilan, isNot(contains('masuk')));
    });

    testWidgets('format email salah ditolak validasi', (tester) async {
      await pasang(tester);

      await isi(tester, 'isian-email', 'bukan-email');
      await isi(tester, 'isian-sandi', 'apa-saja');
      await tester.tap(find.byKey(const Key('tombol-masuk')));
      await tester.pumpAndSettle();

      expect(find.text('Format email tidak valid'), findsOneWidget);
    });

    testWidgets('kata sandi salah menampilkan pesan dari server',
        (tester) async {
      await pasang(tester);

      await isi(tester, 'isian-email', RepositoriAuthPalsu.email);
      await isi(tester, 'isian-sandi', 'salah-total');
      await tester.tap(find.byKey(const Key('tombol-masuk')));
      await tester.pumpAndSettle();

      expect(find.text('Email atau kata sandi salah'), findsOneWidget);
      expect(find.byType(MasukPage), findsOneWidget);
    });

    testWidgets('masuk berhasil menampilkan katalog', (tester) async {
      await pasang(tester);

      await isi(tester, 'isian-email', RepositoriAuthPalsu.email);
      await isi(tester, 'isian-sandi', RepositoriAuthPalsu.sandi);
      await tester.tap(find.byKey(const Key('tombol-masuk')));
      await tester.pumpAndSettle();

      expect(find.byType(MasukPage), findsNothing);
      expect(find.byKey(const Key('tombol-keluar')), findsOneWidget);
    });

    testWidgets('daftar akun baru langsung masuk ke katalog', (tester) async {
      await pasang(tester);

      await tester.tap(find.byKey(const Key('tautan-daftar')));
      await tester.pumpAndSettle();
      await isi(tester, 'isian-nama', 'Budi Santoso');
      await isi(tester, 'isian-email', 'budi@zenvora.test');
      await isi(tester, 'isian-sandi', 'rahasia123');
      await isi(tester, 'isian-konfirmasi', 'rahasia123');
      await tester.tap(find.byKey(const Key('tombol-daftar')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('tombol-keluar')), findsOneWidget);
    });

    testWidgets('kata sandi konfirmasi berbeda ditolak', (tester) async {
      await pasang(tester);

      await tester.tap(find.byKey(const Key('tautan-daftar')));
      await tester.pumpAndSettle();
      await isi(tester, 'isian-nama', 'Budi');
      await isi(tester, 'isian-email', 'budi@zenvora.test');
      await isi(tester, 'isian-sandi', 'rahasia123');
      await isi(tester, 'isian-konfirmasi', 'beda12345');
      await tester.tap(find.byKey(const Key('tombol-daftar')));
      await tester.pumpAndSettle();

      expect(find.text('Kata sandi tidak sama'), findsOneWidget);
    });

    testWidgets('keluar kembali ke layar masuk', (tester) async {
      await pasang(tester, sudahMasuk: true);

      await tester.tap(find.byKey(const Key('tombol-keluar')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tombol-keluar-ya')));
      await tester.pumpAndSettle();

      expect(find.byType(MasukPage), findsOneWidget);
    });
  });
}
