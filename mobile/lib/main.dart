import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/penyedia_auth.dart';
import 'providers/penyedia_katalog.dart';
import 'providers/penyedia_keranjang.dart';
import 'providers/penyedia_pesanan.dart';
import 'providers/penyedia_checkout.dart';
import 'providers/penyedia_antrean.dart';
import 'services/layanan_api.dart';
import 'services/layanan_notifikasi.dart';
import 'services/penangan_notifikasi.dart';
import 'services/repositori_toko.dart';
import 'services/penyimpanan_lokal.dart';
import 'services/penyimpanan_token.dart';
import 'services/repositori_auth.dart';
import 'widgets/spanduk_sinkronisasi.dart';
import 'screens/katalog_page.dart';
import 'screens/masuk_page.dart';
import 'screens/rincian_pesanan_page.dart';
import 'theme/zenvora_warna.dart';

// Dipakai notifikasi untuk membuka halaman dari luar pohon widget
final kunciNavigator = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final lokal = PenyimpananPerangkat();
  final api = LayananApi(
    lokal: lokal,
    penyimpananToken: PenyimpananTokenAman(),
  );

  late final LayananNotifikasi notifikasi;
  notifikasi = LayananNotifikasi(
    api,
    PenanganNotifikasi(
      bukaPesanan: _bukaRincianPesanan,
      segarkan: (id) async {
        final konteks = kunciNavigator.currentContext;
        if (konteks == null) return;
        await konteks.read<PenyediaPesanan>().segarkanDariServer(id);
      },
      tampilkanLokal: (judul, isi, id) =>
          notifikasi.tampilkanLokal(judul, isi, id),
    ),
  );

  runApp(susunAplikasi(
    api,
    lokal,
    repositoriAuth: api,
    kunciNavigator: kunciNavigator,
  ));
  unawaited(notifikasi.mulai());
}

// Saat aplikasi dibuka dari notifikasi (kondisi ditutup), navigator belum
// siap sampai frame pertama selesai digambar.
void _bukaRincianPesanan(int idPesanan) {
  final navigator = kunciNavigator.currentState;
  if (navigator == null) {
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _bukaRincianPesanan(idPesanan));
    return;
  }
  navigator.push(MaterialPageRoute(
      builder: (_) => RincianPesananPage(idPesanan: idPesanan)));
}

// Dipisah agar tes memakai susunan provider yang sama dengan aplikasi asli
Widget susunAplikasi(
  RepositoriToko layananApi,
  PenyimpananLokal lokal, {
  // Tanpa [repositoriAuth] tidak ada akun/penjaga sesi (dipakai tes layar toko)
  RepositoriAuth? repositoriAuth,
  GlobalKey<NavigatorState>? kunciNavigator,
}) {
  return MultiProvider(
    providers: [
      if (repositoriAuth != null)
        ChangeNotifierProvider(
          // Tidak lazy: sesi dipulihkan sejak aplikasi dibuka
          lazy: false,
          create: (_) => PenyediaAuth(repositoriAuth)..pulihkanSesi(),
        ),
      ChangeNotifierProvider(create: (_) => PenyediaKeranjang(layananApi)),
      ChangeNotifierProvider(create: (_) => PenyediaKatalog(layananApi)),
      ChangeNotifierProvider(create: (_) => PenyediaPesanan(layananApi)),
      ChangeNotifierProvider(create: (_) => PenyediaCheckout(layananApi)),
      ChangeNotifierProvider(
        // Tidak lazy: antrean harus dikirim ulang sejak aplikasi dibuka
        lazy: false,
        create: (context) {
          final keranjang = context.read<PenyediaKeranjang>();
          final pesanan = context.read<PenyediaPesanan>();
          final antrean = PenyediaAntrean(
            layananApi,
            lokal,
            saatTerkirim: () {
              keranjang.bersihkan();
              keranjang.muatDiam();
              pesanan.invalidasi();
              pesanan.muat();
            },
          );
          keranjang.sebelumUbah = antrean.pastikanKeranjangBebas;
          if (repositoriAuth != null) {
            context.read<PenyediaAuth>().saatKeluar = () async {
              keranjang.bersihkan();
              kunciNavigator?.currentState?.popUntil((rute) => rute.isFirst);
              pesanan.bersihkan();
              await antrean.batalkanSemua();
            };
          }
          return antrean;
        },
      ),
    ],
    child: AplikasiZenvora(
      kunciNavigator: kunciNavigator,
      denganAkun: repositoriAuth != null,
    ),
  );
}

class AplikasiZenvora extends StatelessWidget {
  final GlobalKey<NavigatorState>? kunciNavigator;

  // false = tanpa penjaga sesi (tes layar toko)
  final bool denganAkun;

  const AplikasiZenvora({
    super.key,
    this.kunciNavigator,
    this.denganAkun = false,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: kunciNavigator,
      title: 'Zenvorā - Toko Online Elektronik & Gawai',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Poppins',
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: ZWarna.oranye,
          onPrimary: ZWarna.hitam,
          secondary: ZWarna.oranyeTerang,
          onSecondary: ZWarna.hitam,
          surface: ZWarna.permukaan,
          onSurface: ZWarna.putih,
          error: ZWarna.galat,
          onError: ZWarna.putih,
        ),
        scaffoldBackgroundColor: ZWarna.hitam,
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          elevation: 0,
          scrolledUnderElevation: 0.5,
          backgroundColor: ZWarna.permukaan,
          foregroundColor: ZWarna.putih,
          titleTextStyle: TextStyle(
            fontFamily: 'Poppins',
            color: ZWarna.putih,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
          iconTheme: IconThemeData(color: ZWarna.putih),
        ),
        cardTheme: CardThemeData(
          color: ZWarna.permukaan,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ZRadius.besar),
            side: const BorderSide(color: ZWarna.batas, width: 0.5),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: tombolUtama(penuh: false),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: tombolSekunder(penuh: false),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: ZWarna.permukaanTinggi,
          labelStyle: const TextStyle(color: ZWarna.teksSekunder, fontSize: 14),
          hintStyle: const TextStyle(color: ZWarna.teksSamar, fontSize: 14),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(ZRadius.sedang),
            borderSide: const BorderSide(color: ZWarna.batas),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(ZRadius.sedang),
            borderSide: const BorderSide(color: ZWarna.batas),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(ZRadius.sedang),
            borderSide: const BorderSide(color: ZWarna.oranye, width: 1.5),
          ),
        ),
        dividerTheme: const DividerThemeData(
          color: ZWarna.batas,
          thickness: 0.5,
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: ZWarna.permukaan,
          selectedItemColor: ZWarna.oranye,
          unselectedItemColor: ZWarna.teksSamar,
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: ZWarna.permukaan,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ZRadius.besar),
          ),
        ),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: ZWarna.permukaanTinggi,
          contentTextStyle: TextStyle(
            fontFamily: 'Poppins',
            color: ZWarna.putih,
            fontSize: 14,
          ),
        ),
        chipTheme: const ChipThemeData(
          backgroundColor: ZWarna.permukaanTinggi,
          selectedColor: ZWarna.oranye,
          labelStyle: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
          side: BorderSide(color: ZWarna.batas),
        ),
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: ZWarna.oranye,
        ),
      ),
      builder: (context, child) => SpandukSinkronisasi(child: child!),
      home: denganAkun ? const _PenjagaSesi() : const KatalogPage(),
    );
  }
}

// Memilih layar awal menurut status sesi: pulih -> splash, belum masuk ->
// layar masuk, sudah masuk -> katalog.
class _PenjagaSesi extends StatelessWidget {
  const _PenjagaSesi();

  @override
  Widget build(BuildContext context) {
    return Selector<PenyediaAuth, StatusAuth>(
      selector: (_, auth) => auth.status,
      builder: (_, status, __) => switch (status) {
        StatusAuth.memuat => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
        StatusAuth.belumMasuk => const MasukPage(),
        StatusAuth.masuk => const KatalogPage(),
      },
    );
  }
}
