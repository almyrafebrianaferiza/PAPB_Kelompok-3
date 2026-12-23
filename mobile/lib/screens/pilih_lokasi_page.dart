import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../theme/zenvora_warna.dart';
import '../widgets/peta_zenvora.dart';

/// Hasil halaman pilih lokasi: titik di peta dan alamat hasil reverse geocoding.
class LokasiTerpilih {
  final LatLng titik;
  final String alamat;

  const LokasiTerpilih(this.titik, this.alamat);
}

/// Pembeli memilih titik pengiriman: ketuk peta atau geser pin, alamat
/// terisi otomatis dari koordinat (OpenStreetMap Nominatim).
class PilihLokasiPage extends StatefulWidget {
  final LatLng? titikAwal;
  final Future<String> Function(double lat, double lon) geocodingBalik;

  /// Lokasi perangkat (GPS). Bisa diganti di tes.
  final Future<LatLng?> Function()? ambilLokasiSaya;

  const PilihLokasiPage({
    super.key,
    this.titikAwal,
    required this.geocodingBalik,
    this.ambilLokasiSaya,
  });

  @override
  State<PilihLokasiPage> createState() => _PilihLokasiPageState();
}

class _PilihLokasiPageState extends State<PilihLokasiPage> {
  final _peta = MapController();
  final _kunciPeta = GlobalKey();

  late LatLng _titik;
  String? _alamat;
  bool _memuatAlamat = false;
  bool _mencariGps = false;
  Timer? _tunda;
  int _nomorPermintaan = 0;

  @override
  void initState() {
    super.initState();
    _titik = widget.titikAwal ?? titikAwalMalang;
    _jadwalkanAlamat();
  }

  @override
  void dispose() {
    _tunda?.cancel();
    super.dispose();
  }

  void _pindahkan(LatLng titik) {
    setState(() => _titik = titik);
    _jadwalkanAlamat();
  }

  // Nominatim membatasi 1 permintaan/detik: tunggu sampai pin berhenti dulu.
  void _jadwalkanAlamat() {
    _tunda?.cancel();
    setState(() => _memuatAlamat = true);
    _tunda = Timer(const Duration(milliseconds: 800), _muatAlamat);
  }

  Future<void> _muatAlamat() async {
    final nomor = ++_nomorPermintaan;
    String? alamat;
    try {
      alamat = await widget.geocodingBalik(_titik.latitude, _titik.longitude);
      // Layanan gagal mengembalikan koordinat mentah; anggap tidak ada alamat.
      if (alamat.startsWith('Lat:')) alamat = null;
    } catch (_) {
      alamat = null;
    }
    if (!mounted || nomor != _nomorPermintaan) return;
    setState(() {
      _alamat = alamat;
      _memuatAlamat = false;
    });
  }

  // Menggeser pin: posisi jari diubah menjadi koordinat peta.
  void _geserPin(DragUpdateDetails detail) {
    final kotak = _kunciPeta.currentContext?.findRenderObject() as RenderBox?;
    if (kotak == null) return;
    // Ujung pin berada ±20 px di bawah jari.
    final lokal = kotak.globalToLocal(detail.globalPosition) + const Offset(0, 20);
    setState(() => _titik = _peta.camera.screenOffsetToLatLng(lokal));
  }

  void _zoom(double perubahan) {
    final kamera = _peta.camera;
    _peta.move(kamera.center, (kamera.zoom + perubahan).clamp(3, 19));
  }

  Future<void> _keLokasiSaya() async {
    setState(() => _mencariGps = true);
    try {
      final titik = await (widget.ambilLokasiSaya ?? _ambilPosisiPerangkat)();
      if (!mounted) return;
      if (titik == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Lokasi perangkat tidak tersedia. Pilih titik di peta.'),
          backgroundColor: ZWarna.peringatan,
        ));
        return;
      }
      _peta.move(titik, 17);
      _pindahkan(titik);
    } finally {
      if (mounted) setState(() => _mencariGps = false);
    }
  }

  static Future<LatLng?> _ambilPosisiPerangkat() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var izin = await Geolocator.checkPermission();
      if (izin == LocationPermission.denied) {
        izin = await Geolocator.requestPermission();
      }
      if (izin == LocationPermission.denied ||
          izin == LocationPermission.deniedForever) {
        return null;
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return LatLng(p.latitude, p.longitude);
    } catch (_) {
      return null;
    }
  }

  void _gunakan() {
    Navigator.pop(context, LokasiTerpilih(_titik, _alamat ?? ''));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ZWarna.latar,
      appBar: AppBar(
        title: const Text('Pilih Lokasi di Peta'),
        backgroundColor: ZWarna.permukaan,
        foregroundColor: ZWarna.hitam,
        elevation: 0,
        scrolledUnderElevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: ZWarna.batas),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  key: _kunciPeta,
                  mapController: _peta,
                  options: MapOptions(
                    initialCenter: _titik,
                    initialZoom: widget.titikAwal == null ? 13 : 16,
                    minZoom: 3,
                    maxZoom: 19,
                    onTap: (_, titik) => _pindahkan(titik),
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                  ),
                  children: [
                    lapisanUbinOsm(),
                    MarkerLayer(markers: [
                      Marker(
                        point: _titik,
                        width: 52,
                        height: 52,
                        alignment: Alignment.topCenter,
                        child: GestureDetector(
                          key: const Key('pin-lokasi'),
                          onPanUpdate: _geserPin,
                          onPanEnd: (_) => _jadwalkanAlamat(),
                          child: const PinPeta(
                            ikon: Icons.home_rounded,
                            ukuran: 52,
                          ),
                        ),
                      ),
                    ]),
                    atribusiOsm(),
                  ],
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  right: 72,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: ZWarna.hitam.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(ZRadius.sedang),
                    ),
                    child: const Text(
                      'Ketuk peta atau geser pin untuk menentukan titik rumah.',
                      style: TextStyle(color: ZWarna.putih, fontSize: 12),
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Column(
                    children: [
                      TombolPeta(
                        ikon: Icons.add,
                        tooltip: 'Perbesar',
                        onPressed: () => _zoom(1),
                      ),
                      const SizedBox(height: 8),
                      TombolPeta(
                        ikon: Icons.remove,
                        tooltip: 'Perkecil',
                        onPressed: () => _zoom(-1),
                      ),
                      const SizedBox(height: 8),
                      TombolPeta(
                        key: const Key('tombol-lokasi-saya'),
                        ikon: _mencariGps
                            ? Icons.hourglass_top_rounded
                            : Icons.my_location_rounded,
                        tooltip: 'Lokasi saya (GPS)',
                        onPressed: _mencariGps ? null : _keLokasiSaya,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _panelAlamat(),
        ],
      ),
    );
  }

  Widget _panelAlamat() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
          18, 16, 18, 16 + MediaQuery.of(context).padding.bottom),
      decoration: const BoxDecoration(
        color: ZWarna.permukaan,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(color: Color(0x1A000000), blurRadius: 16, offset: Offset(0, -4)),
        ],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Lokasi pengiriman',
                style: TextStyle(
                  fontSize: 12,
                  color: ZWarna.teksSamar,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(Icons.location_on_rounded,
                        color: ZWarna.oranye, size: 20),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _memuatAlamat
                        ? const Text(
                            'Mencari alamat...',
                            key: Key('teks-alamat-peta'),
                            style: TextStyle(
                                fontSize: 14, color: ZWarna.teksSekunder),
                          )
                        : Text(
                            _alamat ??
                                'Alamat tidak ditemukan. Titik ini tetap bisa dipakai, '
                                    'lengkapi alamat secara manual nanti.',
                            key: const Key('teks-alamat-peta'),
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.4,
                              fontWeight: _alamat == null
                                  ? FontWeight.w400
                                  : FontWeight.w600,
                              color: _alamat == null
                                  ? ZWarna.teksSekunder
                                  : ZWarna.hitam,
                            ),
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${_titik.latitude.toStringAsFixed(6)}, ${_titik.longitude.toStringAsFixed(6)}',
                key: const Key('teks-koordinat-peta'),
                style: const TextStyle(fontSize: 11.5, color: ZWarna.teksSamar),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  key: const Key('tombol-gunakan-lokasi'),
                  onPressed: _memuatAlamat ? null : _gunakan,
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Gunakan Lokasi Ini'),
                  style: tombolUtama(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
