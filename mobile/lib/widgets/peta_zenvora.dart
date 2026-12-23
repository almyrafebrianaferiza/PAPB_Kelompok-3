import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../theme/zenvora_warna.dart';

// Komponen peta bersama (OpenStreetMap, tanpa API key) untuk halaman pilih
// lokasi dan halaman lacak kurir.

/// Dimatikan di widget test agar tidak memuat ubin peta dari internet.
bool ubinPetaAktif = true;

/// Pusat Kota Malang, dipakai bila belum ada titik apa pun.
const titikAwalMalang = LatLng(-7.9666, 112.6326);

Widget lapisanUbinOsm() {
  if (!ubinPetaAktif) return const SizedBox.shrink();
  return TileLayer(
    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    userAgentPackageName: 'id.ac.itsk.zenvora',
    maxZoom: 19,
  );
}

/// Atribusi wajib OpenStreetMap.
Widget atribusiOsm() => const Align(
      alignment: Alignment.bottomRight,
      child: Padding(
        padding: EdgeInsets.all(6),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Color(0xCCFFFFFF),
            borderRadius: BorderRadius.all(Radius.circular(6)),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Text(
              '© OpenStreetMap',
              style: TextStyle(fontSize: 10, color: ZWarna.teksSekunder),
            ),
          ),
        ),
      ),
    );

/// Pin berbentuk tetesan dengan ikon di dalamnya; ujungnya menunjuk titik.
class PinPeta extends StatelessWidget {
  final IconData ikon;
  final Color warna;
  final double ukuran;

  const PinPeta({
    super.key,
    required this.ikon,
    this.warna = ZWarna.oranye,
    this.ukuran = 44,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: ukuran,
      height: ukuran,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Icon(Icons.location_on, size: ukuran, color: warna, shadows: const [
            Shadow(color: Color(0x55000000), blurRadius: 6, offset: Offset(0, 2)),
          ]),
          Padding(
            padding: EdgeInsets.only(top: ukuran * 0.16),
            child: Container(
              width: ukuran * 0.42,
              height: ukuran * 0.42,
              decoration: const BoxDecoration(
                color: ZWarna.putih,
                shape: BoxShape.circle,
              ),
              child: Icon(ikon, size: ukuran * 0.28, color: warna),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ikon kurir bulat; dicerminkan saat bergerak ke barat agar menghadap arah jalan.
class IkonKurir extends StatelessWidget {
  final bool motor;
  final double arahDerajat;

  const IkonKurir({super.key, required this.motor, this.arahDerajat = 90});

  @override
  Widget build(BuildContext context) {
    final keBarat = arahDerajat > 180 || arahDerajat < 0;
    return Container(
      decoration: BoxDecoration(
        color: ZWarna.hitam,
        shape: BoxShape.circle,
        border: Border.all(color: ZWarna.kuning, width: 2.5),
        boxShadow: const [
          BoxShadow(color: Color(0x66000000), blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      alignment: Alignment.center,
      child: Transform.flip(
        flipX: keBarat,
        child: Icon(
          motor ? Icons.two_wheeler_rounded : Icons.local_shipping_rounded,
          color: ZWarna.putih,
          size: 22,
        ),
      ),
    );
  }
}

/// Tombol bulat kecil di atas peta (zoom, pusatkan, dsb.).
class TombolPeta extends StatelessWidget {
  final IconData ikon;
  final String tooltip;
  final VoidCallback? onPressed;

  const TombolPeta({
    super.key,
    required this.ikon,
    required this.tooltip,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ZWarna.permukaan,
      shape: const CircleBorder(),
      elevation: 3,
      shadowColor: const Color(0x33000000),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(ikon, color: ZWarna.hitam, size: 20),
      ),
    );
  }
}
