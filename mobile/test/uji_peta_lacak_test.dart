// Peta pilih lokasi & simulasi lacak kurir. Tanpa server dan tanpa ubin peta:
// flutter test test/uji_peta_lacak_test.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:zenvora_mobile/main.dart';
import 'package:zenvora_mobile/models/data_lacak.dart';
import 'package:zenvora_mobile/providers/penyedia_antrean.dart';
import 'package:zenvora_mobile/screens/lacak_pesanan_page.dart';
import 'package:zenvora_mobile/screens/pilih_lokasi_page.dart';
import 'package:zenvora_mobile/screens/rincian_pesanan_page.dart';
import 'package:zenvora_mobile/services/layanan_api.dart';
import 'package:zenvora_mobile/services/penyimpanan_lokal.dart';
import 'package:zenvora_mobile/widgets/peta_zenvora.dart';

import 'palsu/repositori_palsu.dart';

const _toko = [-7.9367275, 112.6136713];
const _tujuan = [-7.9719, 112.6219];

/// Jawaban server GET /pesanan/1/lacak; kurir sudah berjalan [lewatDetik].
Map<String, dynamic> dataLacakContoh({
  int lewatDetik = 150,
  int durasi = 300,
  String statusPesanan = 'dikirim',
  String status = 'perjalanan',
  bool tersedia = true,
  bool denganTujuan = true,
}) {
  final sekarang = DateTime.now().toUtc();
  final mulai = sekarang.subtract(Duration(seconds: lewatDetik));
  return {
    'label': 'Simulasi Pengiriman',
    'tersedia': tersedia,
    'pesanan': {
      'id': 1,
      'nomor_pesanan': 'ZNV-UJI-00001',
      'status': statusPesanan,
      'nama_penerima': 'Ahmad',
      'alamat_penerima': 'Jl. Ijen No. 45, Kota Malang',
      'kota_tujuan': 'Kota Malang',
      'item': [
        {'nama_produk': 'Samsung Galaxy A55', 'jumlah': 1}
      ],
    },
    'toko': {
      'nama': 'Zenvora Official Store',
      'alamat': 'Perumahan Garden Palma, Malang',
      'lat': _toko[0],
      'lng': _toko[1],
    },
    'tujuan': denganTujuan ? {'lat': _tujuan[0], 'lng': _tujuan[1]} : null,
    if (tersedia) ...{
      'kurir': {
        'nama': 'Budi',
        'kode': 'ZNV-K01',
        'kendaraan': 'motor',
        'kendaraan_label': 'Motor',
        'plat_nomor': 'N 4512 ZV',
      },
      'perjalanan': {
        'status': status,
        'status_label': 'Dalam Perjalanan',
        'progres': 50,
        'posisi': {'lat': -7.95, 'lng': 112.62},
        'rute': denganTujuan
            ? [
                _toko,
                [-7.955, 112.617],
                _tujuan,
              ]
            : [],
        'sumber_rute': denganTujuan ? 'osrm' : 'tanpa_peta',
        'jarak_meter': 5000,
        'sisa_meter': 2500,
        'durasi_detik': durasi,
        'sisa_detik': durasi - lewatDetik,
        'mulai_pada': mulai.toIso8601String(),
        'eta': mulai.add(Duration(seconds: durasi)).toIso8601String(),
      },
    },
    'linimasa': [
      {'kunci': 'dikemas', 'judul': 'Pesanan Dikemas', 'selesai': true},
      {'kunci': 'diambil', 'judul': 'Kurir Mengambil Paket', 'selesai': true},
      {'kunci': 'perjalanan', 'judul': 'Dalam Perjalanan', 'selesai': true},
      {'kunci': 'hampir_sampai', 'judul': 'Kurir Hampir Sampai', 'selesai': false},
      {'kunci': 'diterima', 'judul': 'Pesanan Diterima', 'selesai': false},
    ],
    'waktu_server': sekarang.toIso8601String(),
  };
}

// Halaman lacak punya timer animasi berkala, jadi tidak memakai
// pumpAndSettle setelah halaman dibuka.
Future<void> bukaHalaman(
    WidgetTester tester, RepositoriPalsu repo, Widget halaman) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(susunAplikasi(repo, PenyimpananMemori()));
  await tester.pumpAndSettle();
  tester
      .state<NavigatorState>(find.byType(Navigator).first)
      .push(MaterialPageRoute(builder: (_) => halaman));
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

// Melepas halaman agar timer berkala ikut berhenti sebelum tes selesai.
Future<void> tutup(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  setUp(() => ubinPetaAktif = false);

  group('Perhitungan rute (sama dengan server)', () {
    const rute = [LatLng(0, 0), LatLng(0, 1), LatLng(0, 2)];

    test('titik di tengah rute dan ujung-ujungnya', () {
      final tengah = titikPadaRute(rute, 0.5);
      expect(tengah.latitude, closeTo(0, 1e-9));
      expect(tengah.longitude, closeTo(1, 1e-6));
      expect(titikPadaRute(rute, 0), rute.first);
      expect(titikPadaRute(rute, 1), rute.last);
      // fraksi di luar 0–1 dijepit, tidak melewati rumah pembeli
      expect(titikPadaRute(rute, 1.7), rute.last);
    });

    test('arah gerak ke timur sekitar 90 derajat', () {
      expect(arahPadaRute(rute, 0.3), closeTo(90, 1));
    });

    test('DataLacak membaca jawaban server', () {
      final d = DataLacak.fromJson(dataLacakContoh());
      expect(d.tersedia, isTrue);
      expect(d.adaPeta, isTrue);
      expect(d.kurir!.nama, 'Budi');
      expect(d.kurir!.pakaiMotor, isTrue);
      expect(d.perjalanan!.rute, hasLength(3));
      expect(d.linimasa, hasLength(5));
      expect(d.tokoNama, 'Zenvora Official Store');
      expect(d.selisihJam.inSeconds.abs(), lessThan(5));
    });

    test('tanpa titik tujuan: peta tidak tersedia', () {
      final d = DataLacak.fromJson(dataLacakContoh(denganTujuan: false));
      expect(d.adaPeta, isFalse);
    });
  });

  group('Checkout dengan titik peta', () {
    Future<Map<String, dynamic>> kirimCheckout(
        {double? lat, double? lng}) async {
      late Map<String, dynamic> body;
      final api = LayananApi(klien: MockClient((r) async {
        body = jsonDecode(r.body) as Map<String, dynamic>;
        return http.Response(
            jsonEncode({
              'status': 'sukses',
              'code': '201',
              'data': {
                'id': 1,
                'nomor_pesanan': 'ZNV-1',
                'status': 'menunggu_pembayaran',
                'total': 1,
                'item': [],
              },
            }),
            201,
            headers: {'content-type': 'application/json'});
      }));
      await api.checkout(
        kunciIdempoten: 'k-1',
        kotaId: 1,
        kurirId: 1,
        metodePembayaranId: 1,
        namaPenerima: 'Ahmad',
        alamatPenerima: 'Malang',
        latPenerima: lat,
        lngPenerima: lng,
      );
      return body;
    }

    test('koordinat ikut terkirim bila dipilih', () async {
      final body = await kirimCheckout(lat: -7.97, lng: 112.62);
      expect(body['lat_penerima'], -7.97);
      expect(body['lng_penerima'], 112.62);
    });

    test('tanpa titik peta: body tetap seperti semula', () async {
      final body = await kirimCheckout();
      expect(body.containsKey('lat_penerima'), isFalse);
      expect(body.containsKey('lng_penerima'), isFalse);
      expect(body['alamat_penerima'], 'Malang');
    });

    test('antrean checkout meneruskan koordinat ke repositori', () async {
      final repo = RepositoriPalsu();
      await repo.tambahKeranjang(1, 1);
      final antrean = PenyediaAntrean(repo, PenyimpananMemori(),
          jedaCobaUlang: const Duration(hours: 1));
      addTearDown(antrean.dispose);

      await antrean.checkout(
        kotaId: 1,
        kurirId: 1,
        metodePembayaranId: 1,
        namaPenerima: 'Ahmad',
        alamatPenerima: 'Malang',
        latPenerima: -7.97,
        lngPenerima: 112.62,
      );

      expect(repo.pesanan.single['lat_penerima'], -7.97);
      expect(repo.pesanan.single['lng_penerima'], 112.62);
    });
  });

  group('Halaman pilih lokasi', () {
    Future<LokasiTerpilih?> bukaPemilih(WidgetTester tester,
        {required Future<String> Function(double, double) geocoding}) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.reset);

      LokasiTerpilih? hasil;
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  hasil = await Navigator.push<LokasiTerpilih>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PilihLokasiPage(
                        geocodingBalik: geocoding,
                        ambilLokasiSaya: () async =>
                            const LatLng(-7.9719, 112.6219),
                      ),
                    ),
                  );
                },
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();
      return hasil;
    }

    testWidgets('alamat dari koordinat tampil lalu titik dikembalikan',
        (tester) async {
      final permintaan = <List<double>>[];
      await bukaPemilih(tester, geocoding: (lat, lon) async {
        permintaan.add([lat, lon]);
        return 'Jl. Ijen No. 45, Kota Malang';
      });

      // reverse geocoding ditunda sampai pin berhenti
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pumpAndSettle();
      expect(find.text('Jl. Ijen No. 45, Kota Malang'), findsOneWidget);
      expect(permintaan, hasLength(1));

      // GPS memindahkan pin dan memuat alamat baru
      await tester.tap(find.byKey(const Key('tombol-lokasi-saya')));
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pumpAndSettle();
      expect(find.text('-7.971900, 112.621900'), findsOneWidget);
      expect(permintaan.last, [-7.9719, 112.6219]);

      await tester.tap(find.byKey(const Key('tombol-gunakan-lokasi')));
      await tester.pumpAndSettle();
      expect(find.byType(PilihLokasiPage), findsNothing);
    });

    testWidgets('geocoding gagal: titik tetap bisa dipakai', (tester) async {
      await bukaPemilih(tester,
          geocoding: (_, __) async => throw Exception('jaringan'));
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pumpAndSettle();

      expect(find.textContaining('Alamat tidak ditemukan'), findsOneWidget);
      await tester.tap(find.byKey(const Key('tombol-gunakan-lokasi')));
      await tester.pumpAndSettle();
      expect(find.byType(PilihLokasiPage), findsNothing);
    });
  });

  group('Halaman lacak kurir (simulasi)', () {
    testWidgets('peta, kurir, ETA, linimasa, dan label simulasi tampil',
        (tester) async {
      final repo = RepositoriPalsu()
        ..tambahPesanan(status: 'dikirim')
        ..dataLacak = dataLacakContoh();

      await bukaHalaman(tester, repo, const LacakPesananPage(idPesanan: 1));

      expect(find.byKey(const Key('peta-lacak')), findsOneWidget);
      expect(find.byKey(const Key('penanda-toko')), findsOneWidget);
      expect(find.byKey(const Key('penanda-tujuan')), findsOneWidget);
      expect(find.byKey(const Key('penanda-kurir')), findsOneWidget);
      expect(find.byKey(const Key('lencana-simulasi')), findsOneWidget);
      expect(find.text('Simulasi Pengiriman'), findsOneWidget);
      expect(find.text('Kurir Simulasi'), findsOneWidget);
      expect(find.text('Budi'), findsOneWidget);
      expect(find.text('ZNV-K01 · Motor · N 4512 ZV'), findsOneWidget);
      expect(find.text('Dalam Perjalanan'), findsWidgets);
      expect(find.textContaining('menit'), findsWidgets);
      expect(find.text('Kurir Hampir Sampai'), findsOneWidget); // linimasa
      expect(find.text('ZNV-UJI-00001'), findsOneWidget);
      expect(find.text('Samsung Galaxy A55'), findsOneWidget);

      await tutup(tester);
    });

    testWidgets('data diperbarui berkala dan berhenti saat kurir tiba',
        (tester) async {
      final repo = RepositoriPalsu()
        ..tambahPesanan(status: 'dikirim')
        ..dataLacak = dataLacakContoh();

      await bukaHalaman(
        tester,
        repo,
        const LacakPesananPage(
          idPesanan: 1,
          selangPembaruan: Duration(seconds: 2),
        ),
      );
      final awal = repo.panggilan.where((p) => p == 'lacakPesanan').length;
      expect(awal, 1);

      // Server melaporkan kurir sudah tiba
      repo.dataLacak =
          dataLacakContoh(lewatDetik: 400, status: 'tiba');
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Paket Tiba di Tujuan'), findsOneWidget);
      expect(find.text('Sudah tiba'), findsOneWidget);
      final setelahTiba =
          repo.panggilan.where((p) => p == 'lacakPesanan').length;

      // Tidak ada perulangan lagi setelah tiba
      await tester.pump(const Duration(seconds: 10));
      expect(repo.panggilan.where((p) => p == 'lacakPesanan').length,
          setelahTiba);

      await tutup(tester);
    });

    testWidgets('pesanan selesai: status diterima', (tester) async {
      final repo = RepositoriPalsu()
        ..tambahPesanan(status: 'selesai')
        ..dataLacak = dataLacakContoh(
            lewatDetik: 900, statusPesanan: 'selesai', status: 'tiba');

      await bukaHalaman(tester, repo, const LacakPesananPage(idPesanan: 1));
      expect(find.text('Pesanan Telah Diterima'), findsOneWidget);
      await tutup(tester);
    });

    testWidgets('tanpa titik tujuan: info tetap tampil tanpa peta',
        (tester) async {
      final repo = RepositoriPalsu()
        ..tambahPesanan(status: 'dikirim')
        ..dataLacak = dataLacakContoh(denganTujuan: false);

      await bukaHalaman(tester, repo, const LacakPesananPage(idPesanan: 1));
      expect(find.byKey(const Key('peta-tidak-tersedia')), findsOneWidget);
      expect(find.byKey(const Key('peta-lacak')), findsNothing);
      expect(find.byKey(const Key('kartu-kurir')), findsOneWidget);
      expect(find.text('Simulasi Pengiriman'), findsOneWidget);
      await tutup(tester);
    });

    testWidgets('belum dikirim: pelacakan belum tersedia', (tester) async {
      final repo = RepositoriPalsu()
        ..tambahPesanan(status: 'diproses')
        ..dataLacak = dataLacakContoh(tersedia: false);

      await bukaHalaman(tester, repo, const LacakPesananPage(idPesanan: 1));
      expect(find.byKey(const Key('lacak-belum-tersedia')), findsOneWidget);
      await tutup(tester);
    });
  });

  group('Tombol di halaman lain', () {
    Future<void> bukaRincian(WidgetTester tester, RepositoriPalsu repo) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(susunAplikasi(repo, PenyimpananMemori()));
      await tester.pumpAndSettle();
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .push(MaterialPageRoute(
              builder: (_) => const RincianPesananPage(idPesanan: 1)));
      await tester.pumpAndSettle();
    }

    testWidgets('rincian pesanan dikirim punya tombol Lacak Kurir',
        (tester) async {
      final repo = RepositoriPalsu()
        ..tambahPesanan(status: 'dikirim')
        ..dataLacak = dataLacakContoh();
      await bukaRincian(tester, repo);

      final tombol = find.byKey(const Key('tombol-lacak-kurir'));
      expect(tombol, findsOneWidget);
      await tester.ensureVisible(tombol);
      await tester.pumpAndSettle();
      await tester.tap(tombol);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(LacakPesananPage), findsOneWidget);
      await tutup(tester);
    });

    testWidgets('pesanan belum dikirim tidak punya tombol Lacak Kurir',
        (tester) async {
      final repo = RepositoriPalsu()..tambahPesanan(status: 'dibayar');
      await bukaRincian(tester, repo);
      expect(find.byKey(const Key('tombol-lacak-kurir')), findsNothing);
    });
  });
}
