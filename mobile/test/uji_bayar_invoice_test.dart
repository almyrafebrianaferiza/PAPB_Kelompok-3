// Bayar lewat Midtrans (buka browser, baca ulang status) dan invoice
// (tampilan + PDF). Tanpa server: flutter test test/uji_bayar_invoice_test.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zenvora_mobile/exceptions/galat_api.dart';
import 'package:zenvora_mobile/main.dart';
import 'package:zenvora_mobile/models/rincian_pesanan.dart';
import 'package:zenvora_mobile/screens/invoice_page.dart';
import 'package:zenvora_mobile/screens/rincian_pesanan_page.dart';
import 'package:zenvora_mobile/services/layanan_api.dart';
import 'package:zenvora_mobile/services/pembuat_invoice.dart';
import 'package:zenvora_mobile/services/penyimpanan_lokal.dart';

import 'palsu/repositori_palsu.dart';

Future<void> pasang(
    WidgetTester tester, RepositoriPalsu repo, Widget halaman) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(susunAplikasi(repo, PenyimpananMemori()));
  await tester.pumpAndSettle();
  tester
      .state<NavigatorState>(find.byType(Navigator).first)
      .push(MaterialPageRoute(builder: (_) => halaman));
  await tester.pumpAndSettle();
}

Future<void> ketuk(WidgetTester tester, Finder sasaran) async {
  await tester.ensureVisible(sasaran);
  await tester.pumpAndSettle();
  await tester.tap(sasaran);
  await tester.pumpAndSettle();
}

final tombolBayar = find.byKey(const Key('tombol-bayar'));
final pesanMenunggu = find.byKey(const Key('menunggu-konfirmasi-bayar'));

void main() {
  group('Invoice (logika & PDF)', () {
    RincianPesanan pesanan(String status) => RincianPesanan.fromJson({
          'id': 1,
          'nomor_pesanan': 'ZNV-UJI-00001',
          'status': status,
          'total': 100000,
          'subtotal': 91000,
          'ongkir': 9000,
          'metode_pembayaran': {
            'kode': 'midtrans',
            'nama': 'Pembayaran Online (Midtrans)'
          },
          'item': [
            {
              'id': 1,
              'produk_id': 1,
              'nama_produk': 'Samsung Galaxy A55',
              'harga_satuan': 91000,
              'jumlah': 1,
              'subtotal_item': 91000,
            }
          ],
          'dibuat_pada': '2026-12-12T08:00:00Z',
        });

    test('status tagihan mengikuti status pesanan', () {
      expect(statusTagihan(pesanan('menunggu_pembayaran')),
          StatusTagihan.belumDibayar);
      expect(statusTagihan(pesanan('dibayar')), StatusTagihan.lunas);
      expect(statusTagihan(pesanan('dikirim')), StatusTagihan.lunas);
      expect(statusTagihan(pesanan('dibatalkan')), StatusTagihan.dibatalkan);
    });

    test('nomor invoice & format tanggal', () {
      expect(nomorInvoice(pesanan('dibayar')), 'INV/ZNV-UJI-00001');
      expect(formatTanggal('2026-12-12T08:00:00Z'), contains('Desember 2026'));
      expect(formatTanggal('bukan-tanggal'), 'bukan-tanggal');
    });

    test('PDF invoice berhasil dibuat', () async {
      final pdf = await buatPdfInvoice(pesanan('dibayar'));

      expect(utf8.decode(pdf.sublist(0, 5), allowMalformed: true), '%PDF-');
      expect(pdf.length, greaterThan(1000));
    });
  });

  group('LayananApi: bayar', () {
    test('memanggil POST /pesanan/{id}/bayar dan mengembalikan URL', () async {
      http.Request? diterima;
      final api = LayananApi(klien: MockClient((r) async {
        diterima = r;
        return http.Response(
            jsonEncode({
              'status': 'sukses',
              'code': '200',
              'data': {
                'order_id': 'ZNV-1',
                'snap_token': 't',
                'redirect_url': 'https://app.sandbox.midtrans.com/x',
              }
            }),
            200);
      }));

      final url = await api.bayarPesanan(7);

      expect(url, 'https://app.sandbox.midtrans.com/x');
      expect(diterima?.method, 'POST');
      expect(diterima?.url.path, '/api/pesanan/7/bayar');
    });
  });

  group('Rincian pesanan: bayar', () {
    late List<Uri> dibuka;

    Future<bool> bukaBerhasil(Uri tautan) async {
      dibuka.add(tautan);
      return true;
    }

    setUp(() => dibuka = []);

    testWidgets('membuka halaman Midtrans dan menunggu konfirmasi',
        (tester) async {
      final repo = RepositoriPalsu()..tambahPesanan();
      await pasang(tester, repo,
          RincianPesananPage(idPesanan: 1, bukaTautan: bukaBerhasil));
      expect(pesanMenunggu, findsNothing);

      await ketuk(tester, tombolBayar);

      expect(dibuka.single.host, 'app.sandbox.midtrans.com');
      expect(pesanMenunggu, findsOneWidget);
      // Perangkat tidak boleh menandai dibayar sendiri
      expect(repo.pesanan.single['status'], 'menunggu_pembayaran');
      expect(find.text('Menunggu Pembayaran'), findsOneWidget);
    });

    testWidgets('kembali ke aplikasi membaca ulang status dari server',
        (tester) async {
      final repo = RepositoriPalsu()..tambahPesanan();
      await pasang(tester, repo,
          RincianPesananPage(idPesanan: 1, bukaTautan: bukaBerhasil));
      await ketuk(tester, tombolBayar);

      // Server menerima notifikasi Midtrans selagi pembeli di browser
      repo.pesanan.single['status'] = 'dibayar';
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.text('Pembayaran Berhasil'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Dibayar'), findsOneWidget);
      expect(tombolBayar, findsNothing);
    });

    testWidgets('konfirmasi Midtrans yang terlambat tetap terbaca otomatis',
        (tester) async {
      final repo = RepositoriPalsu()..tambahPesanan();
      await pasang(tester, repo,
          RincianPesananPage(idPesanan: 1, bukaTautan: bukaBerhasil));
      await ketuk(tester, tombolBayar);

      // Pembeli kembali sebelum notifikasi Midtrans tiba di server
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Pembayaran Berhasil'), findsNothing);

      // Beberapa detik kemudian notifikasi tiba, tanpa tarik-segarkan
      repo.pesanan.single['status'] = 'dibayar';
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      expect(find.text('Pembayaran Berhasil'), findsOneWidget);
    });

    testWidgets(
        'pesanan yang batal saat menunggu bayar tidak memunculkan sukses',
        (tester) async {
      final repo = RepositoriPalsu()..tambahPesanan();
      await pasang(tester, repo,
          RincianPesananPage(idPesanan: 1, bukaTautan: bukaBerhasil));
      await ketuk(tester, tombolBayar);

      repo.pesanan.single['status'] = 'dibatalkan';
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      expect(find.text('Pembayaran Berhasil'), findsNothing);
      expect(find.text('Pembayaran tidak selesai, pesanan dibatalkan.'),
          findsOneWidget);
    });

    testWidgets('browser tidak bisa dibuka menampilkan pesan', (tester) async {
      await pasang(tester, RepositoriPalsu()..tambahPesanan(),
          RincianPesananPage(idPesanan: 1, bukaTautan: (_) async => false));

      await ketuk(tester, tombolBayar);

      expect(
          find.text('Tidak dapat membuka halaman pembayaran.'), findsOneWidget);
      expect(pesanMenunggu, findsNothing);
    });

    testWidgets('offline menampilkan pesan butuh koneksi', (tester) async {
      final repo = RepositoriPalsu()..tambahPesanan();
      await pasang(tester, repo,
          RincianPesananPage(idPesanan: 1, bukaTautan: bukaBerhasil));
      repo.putus = true;

      await ketuk(tester, tombolBayar);

      expect(find.textContaining('Butuh koneksi internet'), findsOneWidget);
      expect(dibuka, isEmpty);
    });

    testWidgets('gateway bermasalah menampilkan pesan layanan pembayaran',
        (tester) async {
      final repo = RepositoriPalsu()..tambahPesanan();
      await pasang(tester, repo,
          RincianPesananPage(idPesanan: 1, bukaTautan: bukaBerhasil));
      repo.galatBerikutnya = ServerException();

      await ketuk(tester, tombolBayar);

      expect(find.textContaining('Layanan pembayaran sedang tidak tersedia'),
          findsOneWidget);
      expect(dibuka, isEmpty);
    });

    testWidgets('setelah checkout halaman bayar langsung dibuka sekali',
        (tester) async {
      await pasang(
          tester,
          RepositoriPalsu()..tambahPesanan(),
          RincianPesananPage(
              idPesanan: 1, bukaTautan: bukaBerhasil, bayarLangsung: true));

      expect(dibuka, hasLength(1));
    });

    testWidgets('pesanan yang sudah dibayar tidak punya tombol bayar',
        (tester) async {
      await pasang(
          tester,
          RepositoriPalsu()..tambahPesanan(status: 'dibayar'),
          RincianPesananPage(
              idPesanan: 1, bukaTautan: bukaBerhasil, bayarLangsung: true));

      expect(tombolBayar, findsNothing);
      expect(dibuka, isEmpty);
    });
  });

  group('Lacak pesanan', () {
    testWidgets('linimasa dan nomor resi tampil dari data server',
        (tester) async {
      final repo = RepositoriPalsu()..tambahPesanan(status: 'dikirim');
      repo.pesanan.single['nomor_resi'] = 'ZNV-RESI-9';
      repo.pesanan.single['riwayat_status'] = [
        {
          'status_ke': 'menunggu_pembayaran',
          'oleh': 'pembeli',
          'waktu': '2026-12-12T08:00:00Z'
        },
        {
          'status_ke': 'dikirim',
          'oleh': 'admin',
          'waktu': '2026-12-13T08:00:00Z'
        },
      ];

      await pasang(tester, repo, const RincianPesananPage(idPesanan: 1));

      expect(find.text('Lacak Pesanan'), findsOneWidget);
      expect(find.text('Pesanan dikirim'), findsOneWidget);
      expect(find.textContaining('Desember 2026'), findsWidgets);
      expect(find.textContaining('Penjual'), findsWidgets);
      expect(find.text('Nomor resi: ZNV-RESI-9'), findsOneWidget);
    });

    testWidgets('update posisi paket tampil sebagai langkah sendiri',
        (tester) async {
      final repo = RepositoriPalsu()..tambahPesanan(status: 'dikirim');
      repo.pesanan.single['riwayat_status'] = [
        {
          'status_dari': 'diproses',
          'status_ke': 'dikirim',
          'oleh': 'admin',
          'waktu': '2026-12-13T08:00:00Z'
        },
        {
          'status_dari': 'dikirim',
          'status_ke': 'dikirim',
          'oleh': 'admin',
          'catatan': 'Paket tiba di hub Surabaya',
          'waktu': '2026-12-14T08:00:00Z'
        },
      ];

      await pasang(tester, repo, const RincianPesananPage(idPesanan: 1));

      expect(find.text('Pesanan dikirim'), findsOneWidget);
      expect(find.text('Paket tiba di hub Surabaya'), findsOneWidget);
    });

    testWidgets('foto bukti sampai tampil di atas tombol Pesanan Diterima',
        (tester) async {
      final repo = RepositoriPalsu()..tambahPesanan(status: 'dikirim');
      repo.pesanan.single['foto_bukti_url'] =
          'https://contoh.test/media/storage/bukti-sampai/a.jpg';

      await pasang(tester, repo, const RincianPesananPage(idPesanan: 1));

      final judulFoto = find.text('Foto Bukti Paket Sampai');
      final tombol = find.text('Pesanan Diterima');
      expect(judulFoto, findsOneWidget);
      expect(tombol, findsOneWidget);
      expect(tester.getTopLeft(judulFoto).dy,
          lessThan(tester.getTopLeft(tombol).dy));
    });

    testWidgets('tanpa foto bukti tidak ada bagian foto', (tester) async {
      final repo = RepositoriPalsu()..tambahPesanan(status: 'dikirim');

      await pasang(tester, repo, const RincianPesananPage(idPesanan: 1));

      expect(find.text('Foto Bukti Paket Sampai'), findsNothing);
    });
  });

  group('Halaman invoice', () {
    testWidgets('dibuka dari rincian dan berstatus LUNAS setelah dibayar',
        (tester) async {
      final repo = RepositoriPalsu()..tambahPesanan(status: 'dibayar');
      await pasang(tester, repo, const RincianPesananPage(idPesanan: 1));

      await ketuk(tester, find.text('Lihat Invoice'));

      expect(find.byType(InvoicePage), findsOneWidget);
      expect(find.text('LUNAS'), findsOneWidget);
      expect(find.text('INV/ZNV-UJI-00001'), findsOneWidget);
      expect(find.byTooltip('Bagikan PDF'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Bagikan / Simpan PDF'), 300,
          scrollable: find.byType(Scrollable).last);
      expect(find.text('Bagikan / Simpan PDF'), findsOneWidget);
    });

    testWidgets('belum dibayar berstatus BELUM DIBAYAR', (tester) async {
      final repo = RepositoriPalsu();
      final p = repo.tambahPesanan();
      await pasang(tester, repo, InvoicePage(pesanan: p));

      expect(find.text('BELUM DIBAYAR'), findsOneWidget);
      expect(find.text('Pembayaran Online (Midtrans)'), findsOneWidget);
    });
  });
}
