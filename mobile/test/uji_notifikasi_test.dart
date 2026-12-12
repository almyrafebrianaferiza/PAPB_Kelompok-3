// Notifikasi pada 3 kondisi aplikasi (dibuka, latar, ditutup) tanpa Firebase:
// flutter test test/uji_notifikasi_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zenvora_mobile/main.dart';
import 'package:zenvora_mobile/providers/penyedia_pesanan.dart';
import 'package:zenvora_mobile/screens/rincian_pesanan_page.dart';
import 'package:zenvora_mobile/services/penangan_notifikasi.dart';
import 'package:zenvora_mobile/services/penyimpanan_lokal.dart';

import 'palsu/repositori_palsu.dart';

class Catatan {
  final dibuka = <int>[];
  final disegarkan = <int?>[];
  final lokal = <String>[];

  late final penangan = PenanganNotifikasi(
    bukaPesanan: dibuka.add,
    segarkan: (id) async => disegarkan.add(id),
    tampilkanLokal: (judul, isi, id) async => lokal.add('$judul|$isi|$id'),
  );
}

const pesanBayar = PesanNotifikasi(
  judul: 'Pembayaran diterima',
  isi: 'Pembayaran ZNV-1 sudah diverifikasi penjual.',
  data: {'jenis': 'pesanan', 'pesanan_id': '7', 'status': 'dibayar'},
);

void main() {
  group('PenanganNotifikasi', () {
    test(
        'app DIBUKA: tampilkan notifikasi lokal & muat ulang, tidak pindah layar',
        () async {
      final c = Catatan();
      await c.penangan.tangani(pesanBayar, KondisiAplikasi.dibuka);

      expect(c.lokal, [
        'Pembayaran diterima|Pembayaran ZNV-1 sudah diverifikasi penjual.|7'
      ]);
      expect(c.disegarkan, [7]);
      expect(c.dibuka, isEmpty);
    });

    test('app di LATAR lalu notifikasi diketuk: muat ulang & buka rincian',
        () async {
      final c = Catatan();
      await c.penangan.tangani(pesanBayar, KondisiAplikasi.latar);

      expect(c.disegarkan, [7]);
      expect(c.dibuka, [7]);
      expect(c.lokal, isEmpty, reason: 'notifikasi sudah ditampilkan sistem');
    });

    test('app DITUTUP lalu dibuka dari notifikasi: langsung buka rincian',
        () async {
      final c = Catatan();
      await c.penangan.tangani(pesanBayar, KondisiAplikasi.ditutup);

      expect(c.dibuka, [7]);
      expect(c.lokal, isEmpty);
    });

    test('notifikasi lokal diketuk membuka pesanan dari payload', () {
      final c = Catatan();
      c.penangan.saatNotifikasiLokalDiketuk('12');
      c.penangan.saatNotifikasiLokalDiketuk(null);
      c.penangan.saatNotifikasiLokalDiketuk('bukan-angka');

      expect(c.dibuka, [12]);
    });

    test('pesan tanpa id pesanan tidak membuka layar apa pun', () async {
      final c = Catatan();
      const umum = PesanNotifikasi(judul: 'Promo', isi: 'Diskon akhir tahun');
      for (final k in KondisiAplikasi.values) {
        await c.penangan.tangani(umum, k);
      }

      expect(c.dibuka, isEmpty);
      expect(c.lokal.single, 'Promo|Diskon akhir tahun|null');
    });
  });

  testWidgets(
      'notifikasi saat rincian terbuka langsung menampilkan status baru',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    final repo = RepositoriPalsu()
      ..tambahPesanan(status: 'menunggu_konfirmasi');
    await tester.pumpWidget(susunAplikasi(repo, PenyimpananMemori()));
    await tester.pumpAndSettle();
    tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute(
            builder: (_) => const RincianPesananPage(idPesanan: 1)));
    await tester.pumpAndSettle();
    expect(find.text('Menunggu Konfirmasi'), findsOneWidget);

    // Penjual memverifikasi di panel admin -> FCM tiba saat app dibuka
    repo.pesanan.single['status'] = 'dibayar';
    final konteks = tester.element(find.byType(RincianPesananPage));
    // Tidak di-await: di zona waktu tes, Future selesai saat frame dipompa
    konteks.read<PenyediaPesanan>().segarkanDariServer(1);
    await tester.pumpAndSettle();

    expect(find.text('Dibayar'), findsOneWidget);
    expect(find.text('Menunggu Konfirmasi'), findsNothing);
  });
}
