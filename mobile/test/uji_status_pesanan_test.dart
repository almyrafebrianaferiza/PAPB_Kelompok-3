// Batal & pesanan diterima dari sisi pembeli. Server ditiru MockClient:
// flutter test test/uji_status_pesanan_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zenvora_mobile/providers/penyedia_pesanan.dart';
import 'package:zenvora_mobile/services/layanan_api.dart';
import 'package:zenvora_mobile/services/penyimpanan_lokal.dart';

void main() {
  test('ubahStatus memperbarui riwayat dan mengirim kunci idempoten', () async {
    String status = 'menunggu_pembayaran';
    String? kunciTerkirim;

    final klien = MockClient((r) async {
      if (r.method == 'PATCH') {
        kunciTerkirim = r.headers['X-Kunci-Idempoten'];
        status = (jsonDecode(r.body) as Map)['status'] as String;
      }
      final data = r.url.path.endsWith('/pesanan')
          ? [
              {
                'id': 1,
                'nomor_pesanan': 'ZNV-1',
                'status': status,
                'total': 5000,
                'jumlah_barang': 1,
                'dibuat_pada': '2026-12-09T00:00:00Z',
              }
            ]
          : {'id': 1, 'status': status};
      return http.Response(
          jsonEncode({'status': 'sukses', 'code': '200', 'data': data}), 200);
    });

    final pesanan =
        PenyediaPesanan(LayananApi(lokal: PenyimpananMemori(), klien: klien));
    await pesanan.muat();
    expect(pesanan.daftar.single.status, 'menunggu_pembayaran');

    final hasil = await pesanan.ubahStatus(1, 'dibatalkan');

    expect(hasil.status, 'dibatalkan');
    expect(pesanan.daftar.single.status, 'dibatalkan');
    expect(kunciTerkirim, matches(RegExp(r'^[0-9a-f]{32}$')));
  });
}
