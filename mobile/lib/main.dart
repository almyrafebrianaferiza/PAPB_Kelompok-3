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
import 'screens/splash_page.dart';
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
    tampilkanSplash: true,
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
  // Animasi logo saat aplikasi dibuka; tes lain tetap langsung ke layar awal
  bool tampilkanSplash = false,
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
      tampilkanSplash: tampilkanSplash,
    ),
  );
}

class AplikasiZenvora extends StatelessWidget {
  final GlobalKey<NavigatorState>? kunciNavigator;

  // false = tanpa penjaga sesi (tes layar toko)
  final bool denganAkun;

  // true = SplashPage tampil sebelum layar masuk/katalog
  final bool tampilkanSplash;

  const AplikasiZenvora({
    super.key,
    this.kunciNavigator,
    this.denganAkun = false,
    this.tampilkanSplash = false,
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
        brightness: Brightness.light,
        colorScheme: const ColorScheme.light(
          primary: ZWarna.oranye,
          onPrimary: ZWarna.putih,
          secondary: ZWarna.hitam,
          onSecondary: ZWarna.putih,
          surface: ZWarna.permukaan,
          onSurface: ZWarna.hitam,
          error: ZWarna.galat,
          onError: ZWarna.putih,
          outline: ZWarna.batas,
        ),
        scaffoldBackgroundColor: ZWarna.latar,
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          elevation: 0,
          scrolledUnderElevation: 0.5,
          surfaceTintColor: Colors.transparent,
          backgroundColor: ZWarna.permukaan,
          foregroundColor: ZWarna.hitam,
          titleTextStyle: TextStyle(
            fontFamily: 'Poppins',
            color: ZWarna.hitam,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
          iconTheme: IconThemeData(color: ZWarna.hitam),
        ),
        cardTheme: CardThemeData(
          color: ZWarna.permukaan,
          elevation: 0,
          margin: EdgeInsets.zero,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ZRadius.besar),
            side: const BorderSide(color: ZWarna.batas, width: 1),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: tombolUtama(penuh: false),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: tombolSekunder(penuh: false),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: ZWarna.oranye,
            textStyle: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: ZWarna.permukaan,
          labelStyle: const TextStyle(color: ZWarna.teksSamar, fontSize: 14),
          floatingLabelStyle: const TextStyle(
            color: ZWarna.oranye,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          hintStyle: const TextStyle(color: ZWarna.teksSamar, fontSize: 14),
          prefixIconColor: ZWarna.teksSamar,
          suffixIconColor: ZWarna.teksSamar,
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
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(ZRadius.sedang),
            borderSide: const BorderSide(color: ZWarna.galat),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(ZRadius.sedang),
            borderSide: const BorderSide(color: ZWarna.galat, width: 1.5),
          ),
        ),
        dividerTheme: const DividerThemeData(
          color: ZWarna.batas,
          thickness: 1,
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: ZWarna.permukaan,
          selectedItemColor: ZWarna.oranye,
          unselectedItemColor: ZWarna.teksSamar,
          elevation: 0,
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: ZWarna.permukaan,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: const TextStyle(
            fontFamily: 'Poppins',
            color: ZWarna.hitam,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
          contentTextStyle: const TextStyle(
            fontFamily: 'Poppins',
            color: ZWarna.teksSekunder,
            fontSize: 14,
            height: 1.45,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ZRadius.ekstra),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: ZWarna.hitam,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ZRadius.sedang),
          ),
          contentTextStyle: const TextStyle(
            fontFamily: 'Poppins',
            color: ZWarna.putih,
            fontSize: 13.5,
          ),
        ),
        chipTheme: const ChipThemeData(
          backgroundColor: ZWarna.permukaan,
          selectedColor: ZWarna.hitam,
          showCheckmark: false,
          labelStyle: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
          side: BorderSide(color: ZWarna.batas),
        ),
        radioTheme: RadioThemeData(
          fillColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected)
                  ? ZWarna.oranye
                  : ZWarna.teksSamar),
        ),
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: ZWarna.oranye,
        ),
      ),
      builder: (context, child) => SpandukSinkronisasi(child: child!),
      home: denganAkun
          ? _PenjagaSesi(tampilkanSplash: tampilkanSplash)
          : const KatalogPage(),
    );
  }
}

// Memilih layar awal menurut status sesi: pulih -> splash, belum masuk ->
// layar masuk, sudah masuk -> katalog.
class _PenjagaSesi extends StatefulWidget {
  final bool tampilkanSplash;

  const _PenjagaSesi({required this.tampilkanSplash});

  @override
  State<_PenjagaSesi> createState() => _PenjagaSesiState();
}

class _PenjagaSesiState extends State<_PenjagaSesi> {
  late bool _splashSelesai = !widget.tampilkanSplash;

  @override
  Widget build(BuildContext context) {
    return Selector<PenyediaAuth, StatusAuth>(
      selector: (_, auth) => auth.status,
      builder: (_, status, __) {
        if (!widget.tampilkanSplash) return _layarUntuk(status);

        // Splash bertahan sampai animasinya selesai DAN sesi selesai
        // dipulihkan, lalu memudar ke layar masuk/katalog.
        final layar = !_splashSelesai || status == StatusAuth.memuat
            ? SplashPage(
                saatSelesai: () => setState(() => _splashSelesai = true),
              )
            : _layarUntuk(status);
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: layar,
        );
      },
    );
  }

  static Widget _layarUntuk(StatusAuth status) => switch (status) {
        StatusAuth.memuat => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
        StatusAuth.belumMasuk => const MasukPage(),
        StatusAuth.masuk => const KatalogPage(),
      };
}
