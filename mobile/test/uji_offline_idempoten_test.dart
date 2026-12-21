// Offline-first & kunci idempoten. Server ditiru MockClient, jadi tes ini
// berjalan tanpa backend: flutter test test/uji_offline_idempoten_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zenvora_mobile/exceptions/galat_api.dart';
import 'package:zenvora_mobile/providers/penyedia_antrean.dart';
import 'package:zenvora_mobile/services/layanan_api.dart';
import 'package:zenvora_mobile/services/penyimpanan_lokal.dart';

class ServerTiruan {
  bool online = true;
  int kodeGagal = 0;

  // Kunci yang diterima server, berurutan
  final List<String> kunciDiterima = [];
  // Kunci unik -> id pesanan, meniru perilaku idempoten backend
  final Map<String, int> pesanan = {};
  // true: pesanan dibuat tetapi balasannya hilang di jalan
  bool hilangkanBalasan = false;

  late final LayananApi api;
  final lokal = PenyimpananMemori();

  ServerTiruan() {
    api = LayananApi(lokal: lokal, klien: MockClient(_layani));
  }

  Future<http.Response> _layani(http.Request r) async {
    if (!online) throw http.ClientException('offline');
    if (r.url.path.endsWith('/keranjang')) {
      return _balas({'item': [], 'total_jumlah': 3, 'subtotal': 5000});
    }
    final kunci = r.headers['X-Kunci-Idempoten']!;
    kunciDiterima.add(kunci);
    if (kodeGagal != 0) {
      return http.Response(
          jsonEncode(
              {'status': 'gagal', 'code': '$kodeGagal', 'message': 'ditolak'}),
          kodeGagal);
    }
    final id = pesanan.putIfAbsent(kunci, () => pesanan.length + 1);
    if (hilangkanBalasan) throw http.ClientException('putus');
    return _balas({'id': id, 'status': 'menunggu_pembayaran'});
  }

  http.Response _balas(Object data) => http.Response(
      jsonEncode({'status': 'sukses', 'code': '200', 'data': data}), 200);

  PenyediaAntrean antrean() =>
      PenyediaAntrean(api, lokal, jedaCobaUlang: const Duration(hours: 1));
}

Future<dynamic> pesan(PenyediaAntrean a) => a.checkout(
      kotaId: 1,
      kurirId: 1,
      metodePembayaranId: 1,
      namaPenerima: 'Ahmad Fauzi',
      alamatPenerima: 'Jl. Ijen No. 45, Malang',
    );

void main() {
  late ServerTiruan server;
  late PenyediaAntrean antrean;

  setUp(() {
    server = ServerTiruan();
    antrean = server.antrean();
  });

  tearDown(() => antrean.dispose());

  test('dua ketukan bersamaan hanya mengirim satu permintaan', () async {
    await Future.wait([pesan(antrean), pesan(antrean)]);

    expect(server.kunciDiterima, hasLength(1));
    expect(server.pesanan, hasLength(1));
    expect(antrean.jumlah, 0);
  });

  test('balasan hilang: dikirim ulang dengan kunci sama, pesanan tetap satu',
      () async {
    server.hilangkanBalasan = true;
    expect(await pesan(antrean), isNull);
    expect(antrean.adaCheckout, isTrue);

    server.hilangkanBalasan = false;
    await antrean.sinkronkan();

    expect(server.kunciDiterima.toSet(), hasLength(1));
    expect(server.pesanan, hasLength(1));
    expect(antrean.jumlah, 0);
  });

  test('antrean bertahan setelah aplikasi ditutup lalu dibuka lagi', () async {
    server.online = false;
    await pesan(antrean);
    antrean.dispose();

    server.online = true;
    antrean = server.antrean();
    await antrean.sinkronkan();
    await Future<void>.delayed(Duration.zero);

    expect(server.pesanan, hasLength(1));
    expect(antrean.jumlah, 0);
  });

  test('antrean versi lama (bukti/konfirmasi) dibuang saat dipulihkan',
      () async {
    await server.lokal.tulis(
        'antrean_pembayaran',
        jsonEncode([
          {
            'jenis': 'konfirmasi',
            'kunci': 'lama-1',
            'data': {'pesanan_id': 7}
          },
          {
            'jenis': 'bukti',
            'kunci': 'lama-2',
            'data': {'pesanan_id': 8}
          },
        ]));

    final dipulihkan = server.antrean();
    await dipulihkan.sinkronkan();

    expect(dipulihkan.jumlah, 0);
    expect(await server.lokal.baca('antrean_pembayaran'), '[]');
  });

  test('penolakan server (409) tidak diulang terus', () async {
    server.kodeGagal = 409;

    await expectLater(pesan(antrean), throwsA(isA<BentrokException>()));
    expect(antrean.jumlah, 0);
  });

  test('keranjang terkunci selama checkout belum terkirim', () async {
    server.online = false;
    await pesan(antrean);

    await expectLater(antrean.pastikanKeranjangBebas(),
        throwsA(isA<KeranjangTerkunciException>()));
  });

  test('data keranjang tetap terbaca dari perangkat saat offline', () async {
    await server.api.ambilKeranjang();
    server.online = false;

    expect((await server.api.keranjangLokal())?.totalJumlah, 3);
  });
}
