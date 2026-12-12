// Widget test layar dengan repositori palsu: susunan provider sama dengan
// aplikasi asli (susunAplikasi), hanya sumber datanya diganti.
// flutter test test/uji_widget_layar_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenvora_mobile/main.dart';
import 'package:zenvora_mobile/screens/rincian_pesanan_page.dart';
import 'package:zenvora_mobile/screens/riwayat_pesanan_page.dart';
import 'package:zenvora_mobile/services/penyimpanan_lokal.dart';

import 'palsu/repositori_palsu.dart';

// Memasang aplikasi lalu (opsional) langsung membuka [halaman].
Future<void> pasang(WidgetTester tester, RepositoriPalsu repo,
    {Widget? halaman}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(susunAplikasi(repo, PenyimpananMemori()));
  await tester.pumpAndSettle();
  if (halaman != null) {
    final navigator =
        tester.state<NavigatorState>(find.byType(Navigator).first);
    navigator.push(MaterialPageRoute(builder: (_) => halaman));
    await tester.pumpAndSettle();
  }
}

// Chip filter berada di daftar horizontal: chip di ujung baru dibangun
// setelah digulir.
Future<void> ketukChip(WidgetTester tester, String label) async {
  await tester.scrollUntilVisible(find.text(label), 80,
      scrollable: find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.right));
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  group('Katalog', () {
    testWidgets('menampilkan produk dari repositori', (tester) async {
      await pasang(tester, RepositoriPalsu());
      await tester.scrollUntilVisible(find.text('Samsung Galaxy A55'), 300,
          scrollable: find.byType(Scrollable).last);

      expect(find.text('Samsung Galaxy A55'), findsOneWidget);
    });

    testWidgets('server tak terjangkau menampilkan tampilan galat',
        (tester) async {
      await pasang(tester, RepositoriPalsu()..putus = true);

      expect(find.text('Coba Lagi'), findsWidgets);
    });
  });

  group('Riwayat pesanan', () {
    testWidgets('filter status menyaring daftar', (tester) async {
      final repo = RepositoriPalsu()
        ..tambahPesanan(status: 'selesai')
        ..tambahPesanan(status: 'dikirim')
        ..tambahPesanan();
      await pasang(tester, repo, halaman: const RiwayatPesananPage());

      expect(find.text('ZNV-UJI-00001'), findsOneWidget);
      expect(find.text('ZNV-UJI-00003'), findsOneWidget);
      expect(find.text('Semua (3)'), findsOneWidget);

      await ketukChip(tester, 'Selesai (1)');
      expect(find.text('ZNV-UJI-00001'), findsOneWidget);
      expect(find.text('ZNV-UJI-00003'), findsNothing);
    });

    testWidgets('filter tanpa hasil menampilkan pesan kosong', (tester) async {
      final repo = RepositoriPalsu()..tambahPesanan();
      await pasang(tester, repo, halaman: const RiwayatPesananPage());

      await ketukChip(tester, 'Dibatalkan (0)');
      expect(find.text('Tidak Ada Pesanan'), findsOneWidget);

      await tester.tap(find.text('Tampilkan Semua'));
      await tester.pumpAndSettle();
      expect(find.text('ZNV-UJI-00001'), findsOneWidget);
    });
  });

  group('Rincian pesanan', () {
    testWidgets('belum dibayar: bisa bayar dan batal', (tester) async {
      final repo = RepositoriPalsu()
        ..tambahPesanan(metodeKode: 'tunai_di_tempat');
      await pasang(tester, repo,
          halaman: const RincianPesananPage(idPesanan: 1));

      expect(find.text('Saya Sudah Bayar'), findsOneWidget);
      expect(find.text('Batalkan Pesanan'), findsOneWidget);
      expect(find.text('Pesanan Diterima'), findsNothing);
    });

    testWidgets('membatalkan lewat dialog konfirmasi', (tester) async {
      final repo = RepositoriPalsu()
        ..tambahPesanan(metodeKode: 'tunai_di_tempat');
      await pasang(tester, repo,
          halaman: const RincianPesananPage(idPesanan: 1));

      await tester.ensureVisible(find.text('Batalkan Pesanan'));
      await tester.tap(find.text('Batalkan Pesanan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ya, Batalkan'));
      await tester.pumpAndSettle();

      expect(repo.pesanan.single['status'], 'dibatalkan');
      expect(find.text('Dibatalkan'), findsOneWidget);
      expect(find.text('Batalkan Pesanan'), findsNothing);
    });

    testWidgets('dikirim: tombol Pesanan Diterima menyelesaikan pesanan',
        (tester) async {
      final repo = RepositoriPalsu()..tambahPesanan(status: 'dikirim');
      await pasang(tester, repo,
          halaman: const RincianPesananPage(idPesanan: 1));

      expect(find.text('Batalkan Pesanan'), findsNothing);
      await tester.ensureVisible(find.text('Pesanan Diterima'));
      await tester.tap(find.text('Pesanan Diterima'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ya, Sudah Diterima'));
      await tester.pumpAndSettle();

      expect(repo.pesanan.single['status'], 'selesai');
      expect(find.text('Selesai'), findsOneWidget);
    });

    testWidgets('batal saat offline menampilkan pesan butuh koneksi',
        (tester) async {
      final repo = RepositoriPalsu()
        ..tambahPesanan(metodeKode: 'tunai_di_tempat');
      await pasang(tester, repo,
          halaman: const RincianPesananPage(idPesanan: 1));

      repo.putus = true;
      await tester.ensureVisible(find.text('Batalkan Pesanan'));
      await tester.tap(find.text('Batalkan Pesanan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ya, Batalkan'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Butuh koneksi internet'), findsOneWidget);
      expect(repo.pesanan.single['status'], 'menunggu_pembayaran');
    });
  });
}
