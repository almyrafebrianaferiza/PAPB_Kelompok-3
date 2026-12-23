import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

// Data halaman lacak dari GET /api/pesanan/{id}/lacak.
// Posisi kurir adalah SIMULASI dari server, bukan GPS nyata.

class LangkahLacak {
  final String kunci;
  final String judul;
  final String? keterangan;
  final bool selesai;
  final DateTime? waktu;

  const LangkahLacak({
    required this.kunci,
    required this.judul,
    this.keterangan,
    required this.selesai,
    this.waktu,
  });

  factory LangkahLacak.fromJson(Map<String, dynamic> json) => LangkahLacak(
        kunci: json['kunci'] as String? ?? '',
        judul: json['judul'] as String? ?? '',
        keterangan: json['keterangan'] as String?,
        selesai: json['selesai'] as bool? ?? false,
        waktu: DateTime.tryParse(json['waktu'] as String? ?? '')?.toLocal(),
      );
}

class KurirLacak {
  final String nama;
  final String kode;
  final String kendaraan; // motor | mobil_box
  final String kendaraanLabel;
  final String platNomor;

  const KurirLacak({
    required this.nama,
    required this.kode,
    required this.kendaraan,
    required this.kendaraanLabel,
    required this.platNomor,
  });

  bool get pakaiMotor => kendaraan == 'motor';

  factory KurirLacak.fromJson(Map<String, dynamic> json) => KurirLacak(
        nama: json['nama'] as String? ?? '-',
        kode: json['kode'] as String? ?? '-',
        kendaraan: json['kendaraan'] as String? ?? 'motor',
        kendaraanLabel: json['kendaraan_label'] as String? ?? '-',
        platNomor: json['plat_nomor'] as String? ?? '-',
      );
}

class PerjalananLacak {
  final String status; // diambil | perjalanan | hampir_sampai | tiba
  final String statusLabel;
  final double progres; // 0–100
  final LatLng? posisi;
  final List<LatLng> rute;
  final String sumberRute; // osrm | perkiraan | tanpa_peta
  final int jarakMeter;
  final int sisaMeter;
  final int durasiDetik;
  final DateTime mulaiPada;
  final DateTime eta;

  const PerjalananLacak({
    required this.status,
    required this.statusLabel,
    required this.progres,
    required this.posisi,
    required this.rute,
    required this.sumberRute,
    required this.jarakMeter,
    required this.sisaMeter,
    required this.durasiDetik,
    required this.mulaiPada,
    required this.eta,
  });

  bool get tiba => status == 'tiba';
  bool get rutePerkiraan => sumberRute == 'perkiraan';

  factory PerjalananLacak.fromJson(Map<String, dynamic> json) {
    final posisi = json['posisi'] as Map<String, dynamic>?;
    return PerjalananLacak(
      status: json['status'] as String? ?? 'diambil',
      statusLabel: json['status_label'] as String? ?? '',
      progres: (json['progres'] as num?)?.toDouble() ?? 0,
      posisi: posisi == null ? null : _titik(posisi),
      rute: [
        for (final t in (json['rute'] as List? ?? const []))
          if (t is List && t.length >= 2)
            LatLng((t[0] as num).toDouble(), (t[1] as num).toDouble()),
      ],
      sumberRute: json['sumber_rute'] as String? ?? 'tanpa_peta',
      jarakMeter: (json['jarak_meter'] as num?)?.toInt() ?? 0,
      sisaMeter: (json['sisa_meter'] as num?)?.toInt() ?? 0,
      durasiDetik: (json['durasi_detik'] as num?)?.toInt() ?? 1,
      mulaiPada: DateTime.parse(json['mulai_pada'] as String).toLocal(),
      eta: DateTime.parse(json['eta'] as String).toLocal(),
    );
  }
}

class ItemLacak {
  final String namaProduk;
  final int jumlah;

  const ItemLacak(this.namaProduk, this.jumlah);
}

class DataLacak {
  final String label;
  final bool tersedia;
  final String nomorPesanan;
  final String statusPesanan;
  final String namaPenerima;
  final String alamatPenerima;
  final String? kotaTujuan;
  final List<ItemLacak> item;
  final String tokoNama;
  final String tokoAlamat;
  final LatLng toko;
  final LatLng? tujuan;
  final KurirLacak? kurir;
  final PerjalananLacak? perjalanan;
  final List<LangkahLacak> linimasa;

  /// Selisih jam perangkat terhadap jam server (server - perangkat).
  final Duration selisihJam;

  const DataLacak({
    required this.label,
    required this.tersedia,
    required this.nomorPesanan,
    required this.statusPesanan,
    required this.namaPenerima,
    required this.alamatPenerima,
    this.kotaTujuan,
    required this.item,
    required this.tokoNama,
    required this.tokoAlamat,
    required this.toko,
    this.tujuan,
    this.kurir,
    this.perjalanan,
    required this.linimasa,
    this.selisihJam = Duration.zero,
  });

  bool get adaPeta =>
      tujuan != null && (perjalanan?.rute.length ?? 0) >= 2;

  factory DataLacak.fromJson(Map<String, dynamic> json) {
    final pesanan = json['pesanan'] as Map<String, dynamic>? ?? const {};
    final toko = json['toko'] as Map<String, dynamic>? ?? const {};
    final tujuan = json['tujuan'] as Map<String, dynamic>?;
    final kurir = json['kurir'] as Map<String, dynamic>?;
    final perjalanan = json['perjalanan'] as Map<String, dynamic>?;
    final waktuServer = DateTime.tryParse(json['waktu_server'] as String? ?? '');

    return DataLacak(
      label: json['label'] as String? ?? 'Simulasi Pengiriman',
      tersedia: json['tersedia'] as bool? ?? false,
      nomorPesanan: pesanan['nomor_pesanan'] as String? ?? '-',
      statusPesanan: pesanan['status'] as String? ?? '',
      namaPenerima: pesanan['nama_penerima'] as String? ?? '-',
      alamatPenerima: pesanan['alamat_penerima'] as String? ?? '-',
      kotaTujuan: pesanan['kota_tujuan'] as String?,
      item: [
        for (final i in (pesanan['item'] as List? ?? const []))
          ItemLacak(
            (i as Map<String, dynamic>)['nama_produk'] as String? ?? '-',
            (i['jumlah'] as num?)?.toInt() ?? 0,
          ),
      ],
      tokoNama: toko['nama'] as String? ?? 'Zenvora Official Store',
      tokoAlamat: toko['alamat'] as String? ?? '',
      toko: _titik(toko),
      tujuan: tujuan == null ? null : _titik(tujuan),
      kurir: kurir == null ? null : KurirLacak.fromJson(kurir),
      perjalanan:
          perjalanan == null ? null : PerjalananLacak.fromJson(perjalanan),
      linimasa: [
        for (final l in (json['linimasa'] as List? ?? const []))
          LangkahLacak.fromJson(l as Map<String, dynamic>),
      ],
      selisihJam: waktuServer == null
          ? Duration.zero
          : waktuServer.difference(DateTime.now()),
    );
  }
}

LatLng _titik(Map<String, dynamic> json) => LatLng(
      (json['lat'] as num?)?.toDouble() ?? 0,
      (json['lng'] as num?)?.toDouble() ?? 0,
    );

const _jarak = Distance();

/// Titik pada rute setelah menempuh [fraksi] (0–1) dari panjang totalnya.
/// Sama dengan perhitungan server, dipakai untuk menggerakkan ikon kurir
/// dengan halus di antara dua pembaruan data.
LatLng titikPadaRute(List<LatLng> rute, double fraksi) {
  if (rute.isEmpty) return const LatLng(0, 0);
  if (rute.length == 1) return rute.first;

  final f = fraksi.clamp(0.0, 1.0);
  final kumulatif = <double>[0];
  for (var i = 1; i < rute.length; i++) {
    kumulatif.add(kumulatif[i - 1] + _jarak(rute[i - 1], rute[i]));
  }
  final target = f * kumulatif.last;

  for (var i = 1; i < rute.length; i++) {
    if (kumulatif[i] >= target) {
      final panjang = kumulatif[i] - kumulatif[i - 1];
      final t = panjang > 0 ? (target - kumulatif[i - 1]) / panjang : 0.0;
      return LatLng(
        rute[i - 1].latitude + (rute[i].latitude - rute[i - 1].latitude) * t,
        rute[i - 1].longitude +
            (rute[i].longitude - rute[i - 1].longitude) * t,
      );
    }
  }
  return rute.last;
}

/// Arah gerak (derajat dari utara) di sekitar fraksi tertentu.
double arahPadaRute(List<LatLng> rute, double fraksi) {
  if (rute.length < 2) return 0;
  final a = titikPadaRute(rute, math.max(0, fraksi - 0.002));
  final b = titikPadaRute(rute, math.min(1, fraksi + 0.002));
  return _jarak.bearing(a, b);
}
