// Transfer manual: unggah bukti (kamera/galeri palsu), antrean offline,
// dan invoice (tampilan + PDF). Tanpa server:
// flutter test test/uji_bukti_invoice_test.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:zenvora_mobile/main.dart';
import 'package:zenvora_mobile/models/rincian_pesanan.dart';
import 'package:zenvora_mobile/providers/penyedia_antrean.dart';
import 'package:zenvora_mobile/screens/invoice_page.dart';
import 'package:zenvora_mobile/screens/rincian_pesanan_page.dart';
import 'package:zenvora_mobile/services/pembuat_invoice.dart';
import 'package:zenvora_mobile/services/penyimpanan_lokal.dart';
import 'package:zenvora_mobile/widgets/pemilih_bukti.dart';

import 'palsu/repositori_palsu.dart';

// PNG 1x1 piksel: cukup untuk Image.memory di pratinjau
final fotoContoh = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==');

Future<void> pasang(WidgetTester tester, RepositoriPalsu repo, Widget halaman,
    {PenyimpananLokal? lokal}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(susunAplikasi(repo, lokal ?? PenyimpananMemori()));
  await tester.pumpAndSettle();
  tester
      .state<NavigatorState>(find.byType(Navigator).first)
      .push(MaterialPageRoute(builder: (_) => halaman));
  await tester.pumpAndSettle();
}

Future<void> ketuk(WidgetTester tester, String teks) async {
  await tester.ensureVisible(find.text(teks).last);
  await tester.tap(find.text(teks).last);
  await tester.pumpAndSettle();
}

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
            'kode': 'transfer_manual',
            'nama': 'Transfer Manual'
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
      expect(statusTagihan(pesanan('menunggu_konfirmasi')),
          StatusTagihan.menungguVerifikasi);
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

  group('Antrean bukti transfer', () {
    test('offline: bukti disimpan lalu terkirim dengan kunci yang sama',
        () async {
      final repo = RepositoriPalsu()..tambahPesanan();
      final lokal = PenyimpananMemori();
      final antrean =
          PenyediaAntrean(repo, lokal, jedaCobaUlang: const Duration(hours: 1));
      addTearDown(antrean.dispose);

      repo.putus = true;
      expect(await antrean.kirimBukti(1, fotoContoh, 'bukti.jpg'), isNull);
      expect(antrean.menungguKonfirmasi(1), isTrue);

      // Aplikasi "ditutup lalu dibuka": antrean dipulihkan dari penyimpanan
      final antreanBaru =
          PenyediaAntrean(repo, lokal, jedaCobaUlang: const Duration(hours: 1));
      addTearDown(antreanBaru.dispose);
      repo.putus = false;
      await antreanBaru.sinkronkan();

      expect(antreanBaru.menungguKonfirmasi(1), isFalse);
      expect(repo.pesanan.single['status'], 'menunggu_konfirmasi');
      expect(repo.buktiBayar[1], fotoContoh);
    });
  });

  group('Rincian pesanan transfer', () {
    testWidgets('menampilkan instruksi transfer & tombol unggah bukti',
        (tester) async {
      await pasang(tester, RepositoriPalsu()..tambahPesanan(),
          const RincianPesananPage(idPesanan: 1));

      expect(find.text('Instruksi Transfer Bank'), findsOneWidget);
      expect(find.text('8720 1234 56'), findsOneWidget);
      expect(find.text('Unggah Bukti Transfer'), findsOneWidget);
      expect(find.text('Saya Sudah Bayar'), findsNothing);
      expect(find.text('Batalkan Pesanan'), findsOneWidget);
    });

    testWidgets('nomor rekening bisa disalin tanpa spasi', (tester) async {
      String? disalin;
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          disalin = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));

      await pasang(tester, RepositoriPalsu()..tambahPesanan(),
          const RincianPesananPage(idPesanan: 1));
      await tester.ensureVisible(find.byTooltip('Salin Nomor Rekening'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Salin Nomor Rekening'));
      await tester.pumpAndSettle();

      expect(disalin, '8720123456');
    });

    testWidgets('alur galeri: pilih, pratinjau, kirim -> menunggu konfirmasi',
        (tester) async {
      final repo = RepositoriPalsu()..tambahPesanan();
      ImageSource? sumberDiminta;
      await pasang(
        tester,
        repo,
        RincianPesananPage(
          idPesanan: 1,
          ambilGambar: (s) async {
            sumberDiminta = s;
            return XFile.fromData(fotoContoh, name: 'bukti.jpg');
          },
        ),
      );

      await ketuk(tester, 'Unggah Bukti Transfer');
      await ketuk(tester, 'Pilih dari Galeri');
      expect(find.text('Kirim bukti ini?'), findsOneWidget);
      await ketuk(tester, 'Kirim Bukti');

      expect(sumberDiminta, ImageSource.gallery);
      expect(repo.buktiBayar[1], fotoContoh);
      expect(find.text('Menunggu Konfirmasi'), findsOneWidget);
      expect(find.text('Unggah Bukti Transfer'), findsNothing);
      expect(find.text('Sedang diverifikasi penjual.'), findsOneWidget);
    });

    testWidgets('batal di pratinjau tidak mengirim apa pun', (tester) async {
      final repo = RepositoriPalsu()..tambahPesanan();
      await pasang(
        tester,
        repo,
        RincianPesananPage(
          idPesanan: 1,
          ambilGambar: (_) async => XFile.fromData(fotoContoh, name: 'b.jpg'),
        ),
      );

      await ketuk(tester, 'Unggah Bukti Transfer');
      await ketuk(tester, 'Ambil Foto dengan Kamera');
      await ketuk(tester, 'Ganti Foto');

      expect(repo.buktiBayar, isEmpty);
      expect(repo.panggilan, isNot(contains('unggahBuktiBayar')));
    });

    testWidgets('izin kamera ditolak menampilkan pesan yang jelas',
        (tester) async {
      await pasang(
        tester,
        RepositoriPalsu()..tambahPesanan(),
        RincianPesananPage(
          idPesanan: 1,
          ambilGambar: (_) async =>
              throw PlatformException(code: 'camera_access_denied'),
        ),
      );

      await ketuk(tester, 'Unggah Bukti Transfer');
      await ketuk(tester, 'Ambil Foto dengan Kamera');

      expect(find.textContaining('Izin kamera ditolak'), findsOneWidget);
    });

    testWidgets('bukti ditolak penjual: alasan tampil di kartu transfer',
        (tester) async {
      final repo = RepositoriPalsu()..tambahPesanan();
      repo.pesanan.single['catatan_penolakan_bukti'] = 'Nominal tidak sesuai';
      await pasang(tester, repo, const RincianPesananPage(idPesanan: 1));

      expect(find.textContaining('Nominal tidak sesuai'), findsOneWidget);
    });

    testWidgets('pesanan tunai tetap memakai tombol Saya Sudah Bayar',
        (tester) async {
      await pasang(
          tester,
          RepositoriPalsu()..tambahPesanan(metodeKode: 'tunai_di_tempat'),
          const RincianPesananPage(idPesanan: 1));

      expect(find.text('Saya Sudah Bayar'), findsOneWidget);
      expect(find.text('Instruksi Transfer Bank'), findsNothing);
    });
  });

  group('Halaman invoice', () {
    testWidgets('dibuka dari rincian dan berstatus LUNAS setelah dibayar',
        (tester) async {
      final repo = RepositoriPalsu()..tambahPesanan(status: 'dibayar');
      repo.buktiBayar[1] = fotoContoh;
      await pasang(tester, repo, const RincianPesananPage(idPesanan: 1));

      await ketuk(tester, 'Lihat Invoice');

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
      expect(
          find.textContaining('PT Zenvora Digital Indonesia'), findsOneWidget);
    });
  });

  test('konstanta perkecil foto sesuai batas server', () {
    expect(sisiMaksimalBukti, 1280);
    expect(batasUkuranBukti, 2 * 1024 * 1024);
  });
}
