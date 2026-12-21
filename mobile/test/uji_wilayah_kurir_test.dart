// Kota tujuan menentukan zona kurir; GPS harus memilih kota yang tepat.
import 'package:flutter_test/flutter_test.dart';
import 'package:zenvora_mobile/exceptions/galat_api.dart';
import 'package:zenvora_mobile/models/kota_tujuan.dart';
import 'package:zenvora_mobile/models/kurir.dart';
import 'package:zenvora_mobile/providers/penyedia_checkout.dart';
import 'package:zenvora_mobile/screens/checkout_page.dart';

import 'palsu/repositori_palsu.dart';

KotaTujuan kota(int id, String nama, String provinsi, String zona) =>
    KotaTujuan.fromJson(
        {'id': id, 'nama': nama, 'provinsi': provinsi, 'zona': zona});

final daftarKota = [
  kota(1, 'Kota Malang', 'Jawa Timur', 'kota'),
  kota(2, 'Kabupaten Malang', 'Jawa Timur', 'kota'),
  kota(3, 'Kota Batu', 'Jawa Timur', 'kota'),
  kota(4, 'Kota Surabaya', 'Jawa Timur', 'jawa'),
  kota(28, 'Kota Medan', 'Sumatera Utara', 'nusantara'),
];

Kurir kurir(int id, String zona) => Kurir.fromJson({
      'id': id,
      'nama': 'Kurir $id',
      'wilayah': zona,
      'zona': zona,
      'tarif_per_kg': 1000,
    });

// Server tak terjangkau untuk ?kota_id, tetapi daftar semua kurir tersimpan.
class RepositoriTanpaSaringan extends RepositoriPalsu {
  @override
  Future<List<Kurir>> ambilKurir({int? kotaId}) async {
    if (kotaId != null) throw SambunganGagalException('offline');
    return [kurir(1, 'kota'), kurir(2, 'jawa'), kurir(3, 'nusantara')];
  }
}

void main() {
  group('cocokkanKota', () {
    test('nama kabupaten lengkap tidak tertukar dengan kotanya', () {
      expect(
        cocokkanKota(
                'Jl. Raya Kepanjen, Kabupaten Malang, Jawa Timur', daftarKota)
            ?.id,
        2,
      );
    });

    test('nama inti dipakai bila alamat tidak memuat awalan', () {
      expect(
          cocokkanKota('Klojen, Malang, Jawa Timur 65111', daftarKota)?.id, 1);
      expect(
          cocokkanKota('Jl. Diponegoro, Batu, Jawa Timur', daftarKota)?.id, 3);
    });

    test('kota yang tidak ada di daftar menghasilkan null', () {
      expect(
          cocokkanKota('Kota Kendari, Sulawesi Tenggara', daftarKota), isNull);
    });
  });

  group('model', () {
    test('salinan kota format lama tidak dianggap sah', () {
      final lama = KotaTujuan.fromJson(
          {'city_id': 256, 'city_name': 'Malang', 'label': 'Kota Malang'});
      expect(lama.sah, isFalse);
      expect(daftarKota.first.sah, isTrue);
      expect(daftarKota.last.namaZona, 'Luar pulau');
    });

    test('kurir membaca batas berat dan alasan penolakan', () {
      final k = Kurir.fromJson({
        'id': 1,
        'nama': 'Zenvora Kota',
        'wilayah': 'Malang Raya',
        'zona': 'kota',
        'tarif_per_kg': 4000,
        'max_berat_gram': 20000,
        'bisa_dipakai': false,
        'alasan': 'Total berat 25 kg melebihi batas 20 kg',
      });
      expect(k.bisaDipakai, isFalse);
      expect(k.maxBeratGram, 20000);
      expect(k.alasan, contains('25 kg'));
    });
  });

  group('PenyediaCheckout', () {
    test('kurir kosong sampai kota dipilih', () async {
      final penyedia = PenyediaCheckout(RepositoriPalsu());
      await penyedia.muatOpsi();
      expect(penyedia.daftarKurir, isEmpty);
      expect(penyedia.daftarKota, isNotEmpty);
    });

    test('offline: daftar semua kurir disaring sesuai zona kota', () async {
      final penyedia = PenyediaCheckout(RepositoriTanpaSaringan());
      final hasil = await penyedia.muatKurirKota(daftarKota.last);
      expect(hasil.map((k) => k.id), [3]);
      expect(penyedia.sedangMuatKurir, isFalse);
    });
  });
}
