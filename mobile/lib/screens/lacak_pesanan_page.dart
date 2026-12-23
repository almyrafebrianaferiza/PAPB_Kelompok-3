import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../exceptions/galat_api.dart';
import '../models/data_lacak.dart';
import '../providers/penyedia_pesanan.dart';
import '../theme/zenvora_warna.dart';
import '../widgets/peta_zenvora.dart';
import '../widgets/tampilan_galat.dart';

/// Halaman lacak kurir. Seluruh perjalanan adalah SIMULASI: server
/// menyimpan rute & waktu mulai, aplikasi hanya menghitung posisi dari
/// waktu berjalan sehingga ikon bergerak halus tanpa membebani server.
class LacakPesananPage extends StatefulWidget {
  final int idPesanan;

  /// Selang ambil ulang data dari server.
  final Duration selangPembaruan;

  const LacakPesananPage({
    super.key,
    required this.idPesanan,
    this.selangPembaruan = const Duration(seconds: 10),
  });

  @override
  State<LacakPesananPage> createState() => _LacakPesananPageState();
}

class _LacakPesananPageState extends State<LacakPesananPage> {
  final _peta = MapController();

  DataLacak? _data;
  GalatApi? _galat;
  bool _memuat = true;
  bool _petaSiap = false;

  Timer? _detak; // animasi lokal ±3x per detik
  Timer? _polling; // sinkron status dengan server

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _detak?.cancel();
    _polling?.cancel();
    super.dispose();
  }

  Future<void> _muat({bool diam = false}) async {
    if (!diam) {
      setState(() {
        _memuat = true;
        _galat = null;
      });
    }
    try {
      final data = await context.read<PenyediaPesanan>().lacak(widget.idPesanan);
      if (!mounted) return;
      final pertama = _data == null;
      setState(() {
        _data = data;
        _galat = null;
        _memuat = false;
      });
      _aturTimer();
      if (pertama) _paskanKamera();
    } on GalatApi catch (e) {
      if (!mounted) return;
      // Pembaruan diam yang gagal: tetap tampilkan data terakhir.
      if (diam && _data != null) return;
      setState(() {
        _galat = e;
        _memuat = false;
      });
    }
  }

  // Timer hanya berjalan selama kurir masih di jalan; berhenti saat tiba
  // supaya tidak ada perulangan tanpa akhir.
  void _aturTimer() {
    final jalan = _masihBerjalan;
    if (jalan) {
      _detak ??= Timer.periodic(const Duration(milliseconds: 300), (_) {
        if (!mounted) return;
        setState(() {});
        if (_fraksi >= 1) _muat(diam: true);
      });
      _polling ??=
          Timer.periodic(widget.selangPembaruan, (_) => _muat(diam: true));
    } else {
      _detak?.cancel();
      _polling?.cancel();
      _detak = null;
      _polling = null;
    }
  }

  bool get _masihBerjalan {
    final d = _data;
    if (d == null || !d.tersedia) return false;
    final p = d.perjalanan;
    return p != null && !p.tiba && d.statusPesanan == 'dikirim';
  }

  DateTime get _sekarangServer => DateTime.now().add(_data!.selisihJam);

  /// Fraksi perjalanan 0–1 menurut jam server.
  double get _fraksi {
    final d = _data;
    final p = d?.perjalanan;
    if (d == null || p == null) return 0;
    if (p.tiba || d.statusPesanan == 'selesai') return 1;
    final lewat = _sekarangServer.difference(p.mulaiPada).inMilliseconds;
    return (lewat / (p.durasiDetik * 1000)).clamp(0.0, 1.0);
  }

  LatLng? get _posisiKurir {
    final d = _data;
    final p = d?.perjalanan;
    if (d == null || p == null) return null;
    if (p.rute.length >= 2) return titikPadaRute(p.rute, _fraksi);
    return p.posisi;
  }

  void _paskanKamera() {
    final d = _data;
    if (d == null || !d.adaPeta || !_petaSiap) return;
    _peta.fitCamera(CameraFit.coordinates(
      coordinates: [d.toko, d.tujuan!, ...d.perjalanan!.rute],
      padding: const EdgeInsets.fromLTRB(48, 72, 48, 48),
      maxZoom: 17,
    ));
  }

  void _ikutiKurir() {
    final posisi = _posisiKurir;
    if (posisi == null) return;
    _peta.move(posisi, 17);
  }

  void _zoom(double perubahan) {
    final k = _peta.camera;
    _peta.move(k.center, (k.zoom + perubahan).clamp(3, 19));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ZWarna.latar,
      appBar: AppBar(
        title: const Text('Lacak Kurir'),
        backgroundColor: ZWarna.permukaan,
        foregroundColor: ZWarna.hitam,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _memuat ? null : () => _muat(diam: _data != null),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: ZWarna.batas),
        ),
      ),
      body: _badan(),
    );
  }

  Widget _badan() {
    if (_memuat && _data == null) {
      return const Center(
          child: CircularProgressIndicator(color: ZWarna.oranye));
    }
    final galat = _galat;
    if (galat != null && _data == null) {
      return TampilanGalat(galat: galat, saatCobaLagi: () => _muat());
    }
    final d = _data!;
    if (!d.tersedia) return _belumDikirim(d);

    return LayoutBuilder(builder: (context, batas) {
      final lebar = batas.maxWidth >= 900;
      final panel = _panelInfo(d);
      if (lebar) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _petaAtauPengganti(d)),
            SizedBox(
              width: 420,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: panel,
              ),
            ),
          ],
        );
      }
      return RefreshIndicator(
        color: ZWarna.oranye,
        onRefresh: () => _muat(diam: true),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            SizedBox(
              height: (batas.maxHeight * 0.48).clamp(260.0, 460.0),
              child: _petaAtauPengganti(d),
            ),
            Padding(padding: const EdgeInsets.all(16), child: panel),
          ],
        ),
      );
    });
  }

  // ---------------------------------------------------------------- Peta

  Widget _petaAtauPengganti(DataLacak d) {
    if (!d.adaPeta) {
      return Container(
        key: const Key('peta-tidak-tersedia'),
        color: ZWarna.permukaanTinggi,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(24),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.map_outlined, size: 40, color: ZWarna.teksSamar),
            SizedBox(height: 10),
            Text(
              'Peta belum tersedia untuk pesanan ini karena titik alamat '
              'penerima tidak ditemukan. Status perjalanan tetap diperbarui '
              'di bawah.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: ZWarna.teksSekunder),
            ),
          ],
        ),
      );
    }

    final p = d.perjalanan!;
    final kurir = _posisiKurir;
    final fraksi = _fraksi;
    final terlewati = _potongRute(p.rute, fraksi);

    return Stack(
      children: [
        FlutterMap(
          key: const Key('peta-lacak'),
          mapController: _peta,
          options: MapOptions(
            initialCameraFit: CameraFit.coordinates(
              coordinates: [d.toko, d.tujuan!, ...p.rute],
              padding: const EdgeInsets.fromLTRB(48, 72, 48, 48),
              maxZoom: 17,
            ),
            minZoom: 3,
            maxZoom: 19,
            onMapReady: () => _petaSiap = true,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: [
            lapisanUbinOsm(),
            PolylineLayer(polylines: [
              Polyline(
                points: p.rute,
                strokeWidth: 5,
                color: ZWarna.oranye.withValues(alpha: 0.35),
                pattern: p.rutePerkiraan
                    ? StrokePattern.dashed(segments: const [10, 8])
                    : const StrokePattern.solid(),
              ),
              if (terlewati.length >= 2)
                Polyline(
                  points: terlewati,
                  strokeWidth: 5,
                  color: ZWarna.oranye,
                ),
            ]),
            MarkerLayer(markers: [
              Marker(
                point: d.toko,
                width: 46,
                height: 46,
                alignment: Alignment.topCenter,
                child: GestureDetector(
                  onTap: () => _infoTitik(
                    Icons.storefront_rounded,
                    d.tokoNama,
                    d.tokoAlamat,
                  ),
                  child: const PinPeta(
                    key: Key('penanda-toko'),
                    ikon: Icons.storefront_rounded,
                    warna: ZWarna.hitam,
                    ukuran: 46,
                  ),
                ),
              ),
              Marker(
                point: d.tujuan!,
                width: 46,
                height: 46,
                alignment: Alignment.topCenter,
                child: GestureDetector(
                  onTap: () => _infoTitik(
                    Icons.home_rounded,
                    d.namaPenerima,
                    d.alamatPenerima,
                  ),
                  child: const PinPeta(
                    key: Key('penanda-tujuan'),
                    ikon: Icons.home_rounded,
                    ukuran: 46,
                  ),
                ),
              ),
              if (kurir != null)
                Marker(
                  point: kurir,
                  width: 44,
                  height: 44,
                  child: IkonKurir(
                    key: const Key('penanda-kurir'),
                    motor: d.kurir?.pakaiMotor ?? true,
                    arahDerajat: arahPadaRute(p.rute, fraksi),
                  ),
                ),
            ]),
            atribusiOsm(),
          ],
        ),
        Positioned(
          top: 12,
          left: 12,
          child: _lencanaSimulasi(d.label),
        ),
        Positioned(
          top: 12,
          right: 12,
          child: Column(
            children: [
              TombolPeta(
                  ikon: Icons.add, tooltip: 'Perbesar', onPressed: () => _zoom(1)),
              const SizedBox(height: 8),
              TombolPeta(
                  ikon: Icons.remove,
                  tooltip: 'Perkecil',
                  onPressed: () => _zoom(-1)),
              const SizedBox(height: 8),
              TombolPeta(
                  ikon: Icons.fit_screen_rounded,
                  tooltip: 'Tampilkan seluruh rute',
                  onPressed: _paskanKamera),
              const SizedBox(height: 8),
              TombolPeta(
                  ikon: Icons.near_me_rounded,
                  tooltip: 'Ikuti kurir',
                  onPressed: _ikutiKurir),
            ],
          ),
        ),
      ],
    );
  }

  /// Bagian rute dari toko sampai posisi kurir sekarang.
  List<LatLng> _potongRute(List<LatLng> rute, double fraksi) {
    if (rute.length < 2 || fraksi <= 0) return const [];
    if (fraksi >= 1) return rute;
    const jarak = Distance();
    var total = 0.0;
    for (var i = 1; i < rute.length; i++) {
      total += jarak(rute[i - 1], rute[i]);
    }
    final target = total * fraksi;
    final hasil = <LatLng>[rute.first];
    var tempuh = 0.0;
    for (var i = 1; i < rute.length; i++) {
      final seg = jarak(rute[i - 1], rute[i]);
      if (tempuh + seg >= target) break;
      tempuh += seg;
      hasil.add(rute[i]);
    }
    hasil.add(titikPadaRute(rute, fraksi));
    return hasil;
  }

  void _infoTitik(IconData ikon, String judul, String alamat) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        backgroundColor: ZWarna.hitam,
        content: Row(
          children: [
            Icon(ikon, color: ZWarna.kuning, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text('$judul\n$alamat',
                  style: const TextStyle(fontSize: 12.5, height: 1.4)),
            ),
          ],
        ),
      ));
  }

  Widget _lencanaSimulasi(String label) {
    return Container(
      key: const Key('lencana-simulasi'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: ZWarna.kuning,
        borderRadius: BorderRadius.circular(ZRadius.penuh),
        boxShadow: ZBayangan.halus,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.science_outlined, size: 14, color: ZWarna.hitam),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: ZWarna.hitam,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- Panel

  Widget _panelInfo(DataLacak d) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!d.adaPeta) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: _lencanaSimulasi(d.label),
          ),
          const SizedBox(height: 12),
        ],
        _kartuKurir(d),
        const SizedBox(height: 14),
        _kartuLinimasa(d),
        const SizedBox(height: 14),
        _kartuPesanan(d),
        const SizedBox(height: 14),
        const Text(
          'Posisi kurir pada halaman ini adalah simulasi untuk keperluan demo, '
          'bukan lokasi GPS kurir sungguhan.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11.5, color: ZWarna.teksSamar, height: 1.4),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _kartu({required Widget child, Key? key}) {
    return Container(
      key: key,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ZWarna.permukaan,
        borderRadius: BorderRadius.circular(ZRadius.besar),
        border: Border.all(color: ZWarna.batas),
        boxShadow: ZBayangan.halus,
      ),
      child: child,
    );
  }

  // Status menurut waktu lokal agar label berubah tepat saat ikon bergerak,
  // tidak perlu menunggu polling berikutnya.
  ({String judul, Color warna}) _statusSekarang(DataLacak d) {
    final p = d.perjalanan;
    if (d.statusPesanan == 'selesai') {
      return (judul: 'Pesanan Telah Diterima', warna: ZWarna.sukses);
    }
    if (p == null) return (judul: 'Menunggu kurir', warna: ZWarna.teksSamar);
    final f = _fraksi;
    if (p.tiba || f >= 1) {
      return (judul: 'Paket Tiba di Tujuan', warna: ZWarna.sukses);
    }
    // Ambang sama dengan server: 85% perjalanan atau sisa <= 1 km,
    // tetapi tidak lebih awal dari 10%.
    final ambang = p.jarakMeter > 0
        ? (1 - 1000 / p.jarakMeter).clamp(0.10, 0.85)
        : 0.85;
    if (p.status == 'hampir_sampai' || f >= ambang) {
      return (judul: 'Kurir Hampir Sampai', warna: ZWarna.oranye);
    }
    if (f < 0.05) {
      return (judul: 'Kurir Mengambil Paket', warna: ZWarna.info);
    }
    return (judul: 'Dalam Perjalanan', warna: ZWarna.oranye);
  }

  Widget _kartuKurir(DataLacak d) {
    final k = d.kurir;
    final p = d.perjalanan;
    final status = _statusSekarang(d);
    final f = _fraksi;

    String eta = '-';
    if (p != null) {
      if (d.statusPesanan == 'selesai' || p.tiba || f >= 1) {
        eta = 'Sudah tiba';
      } else {
        final sisa = p.mulaiPada
            .add(Duration(seconds: p.durasiDetik))
            .difference(_sekarangServer);
        final menit = (sisa.inSeconds / 60).ceil();
        eta = menit <= 1 ? '< 1 menit' : '± $menit menit';
      }
    }
    final sisaKm = p == null ? null : (p.jarakMeter * (1 - f)) / 1000;

    return _kartu(
      key: const Key('kartu-kurir'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: ZWarna.hitam,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  (k?.pakaiMotor ?? true)
                      ? Icons.two_wheeler_rounded
                      : Icons.local_shipping_rounded,
                  color: ZWarna.kuning,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            k?.nama ?? 'Kurir',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: ZWarna.hitam,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: ZWarna.kuningLembut,
                            borderRadius: BorderRadius.circular(ZRadius.penuh),
                          ),
                          child: const Text(
                            'Kurir Simulasi',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: ZWarna.peringatan,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      k == null
                          ? '-'
                          : '${k.kode} · ${k.kendaraanLabel} · ${k.platNomor}',
                      style: const TextStyle(
                          fontSize: 12, color: ZWarna.teksSekunder),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(Icons.circle, size: 10, color: status.warna),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  status.judul,
                  key: const Key('status-kurir'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: status.warna,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(ZRadius.penuh),
            child: LinearProgressIndicator(
              value: f,
              minHeight: 7,
              backgroundColor: ZWarna.permukaanTinggi,
              color: ZWarna.oranye,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _angka('Estimasi tiba', eta, key: const Key('teks-eta')),
              _angka('Sisa jarak',
                  sisaKm == null ? '-' : '${sisaKm.toStringAsFixed(1)} km'),
              _angka('Progres', '${(f * 100).round()}%'),
            ],
          ),
          if (p != null && p.rutePerkiraan) ...[
            const SizedBox(height: 10),
            const Text(
              'Rute jalan tidak dapat dimuat, ditampilkan rute perkiraan.',
              style: TextStyle(fontSize: 11.5, color: ZWarna.teksSamar),
            ),
          ],
        ],
      ),
    );
  }

  Widget _angka(String label, String nilai, {Key? key}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 11, color: ZWarna.teksSamar)),
          const SizedBox(height: 2),
          Text(
            nilai,
            key: key,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: ZWarna.hitam,
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuLinimasa(DataLacak d) {
    final langkah = d.linimasa;
    return _kartu(
      key: const Key('kartu-linimasa'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Perjalanan Paket',
            style: TextStyle(
                fontSize: 14.5, fontWeight: FontWeight.w700, color: ZWarna.hitam),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < langkah.length; i++)
            _barisLinimasa(langkah[i], terakhir: i == langkah.length - 1),
        ],
      ),
    );
  }

  Widget _barisLinimasa(LangkahLacak l, {required bool terakhir}) {
    final warna = l.selesai ? ZWarna.oranye : ZWarna.batas;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 22,
            child: Column(
              children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: l.selesai ? ZWarna.oranye : ZWarna.permukaan,
                    shape: BoxShape.circle,
                    border: Border.all(color: warna, width: 2),
                  ),
                  child: l.selesai
                      ? const Icon(Icons.check, size: 11, color: ZWarna.putih)
                      : null,
                ),
                if (!terakhir)
                  Expanded(child: Container(width: 2, color: warna)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: terakhir ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.judul,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: l.selesai ? FontWeight.w600 : FontWeight.w500,
                      color: l.selesai ? ZWarna.hitam : ZWarna.teksSamar,
                    ),
                  ),
                  if (l.keterangan != null && l.keterangan!.isNotEmpty)
                    Text(
                      l.keterangan!,
                      style: const TextStyle(
                          fontSize: 12, color: ZWarna.teksSekunder, height: 1.35),
                    ),
                  if (l.waktu != null)
                    Text(
                      _jam(l.waktu!),
                      style: const TextStyle(
                          fontSize: 11, color: ZWarna.teksSamar),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuPesanan(DataLacak d) {
    return _kartu(
      key: const Key('kartu-pesanan-lacak'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.receipt_long_outlined,
                  size: 18, color: ZWarna.oranye),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  d.nomorPesanan,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const Divider(height: 22, color: ZWarna.batas),
          _barisInfo(Icons.storefront_outlined, d.tokoNama, d.tokoAlamat),
          const SizedBox(height: 10),
          _barisInfo(Icons.person_pin_circle_outlined, d.namaPenerima,
              d.alamatPenerima),
          if (d.item.isNotEmpty) ...[
            const Divider(height: 22, color: ZWarna.batas),
            for (final i in d.item)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(i.namaProduk,
                          style: const TextStyle(fontSize: 12.5)),
                    ),
                    Text('x${i.jumlah}',
                        style: const TextStyle(
                            fontSize: 12.5, color: ZWarna.teksSekunder)),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _barisInfo(IconData ikon, String judul, String isi) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(ikon, size: 18, color: ZWarna.teksSekunder),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(judul,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600)),
              Text(isi,
                  style: const TextStyle(
                      fontSize: 12, color: ZWarna.teksSekunder, height: 1.35)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _belumDikirim(DataLacak d) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          key: const Key('lacak-belum-tersedia'),
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.inventory_2_outlined,
                size: 48, color: ZWarna.teksSamar),
            const SizedBox(height: 12),
            const Text(
              'Pelacakan belum tersedia',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Pesanan ${d.nomorPesanan} belum diserahkan ke kurir. Lacak kurir '
              'aktif setelah status pesanan menjadi Dikirim.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: ZWarna.teksSekunder),
            ),
          ],
        ),
      ),
    );
  }

  static String _jam(DateTime t) =>
      '${t.day.toString().padLeft(2, '0')}/${t.month.toString().padLeft(2, '0')} '
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}
