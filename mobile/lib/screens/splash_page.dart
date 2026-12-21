import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Logo berlatar transparan (versi latar terang: tulisan hitam), ukuran asli
// 2048x768: ikon Z di kiri, tulisan dan tagline di kanan. Batas keduanya
// berbentuk tangga karena garis oranye tagline (mulai x=708) lebih ke kiri
// daripada ujung swoosh ikon (x=730). Konstanta memakai skala 2048.
const _rasioLogo = 2048 / 768;
const _batasIkonAtas = 738 / 2048;
const _batasIkonBawah = 704 / 2048;
const _garisTagline = 480 / 768;

// Harus sama dengan @color/latar_splash di Android dan latar
// LaunchScreen iOS agar peralihan dari layar native tidak terlihat.
const _latarSplash = Color(0xFFFFFFFF);

// Titik tengah ikon Z di dalam gambar, untuk poros putar dan skala
const _pusatIkon = Alignment(-0.626, -0.099);

// Geseran awal (fraksi lebar logo) agar ikon tepat di tengah layar sebelum
// tulisan muncul
const _geserAwal = 0.313;

// Berkas sudah 1024 px: cukup tajam di layar HP dan cepat didekode
const _logo = AssetImage('assets/images/logo-zenvora-latar-terang.png');

// Layar pembuka: ikon Z terbentuk di tengah, lalu tulisan Zenvora tersapu
// masuk dari kiri. Total ±1,1 detik; [saatSelesai] dipanggil sesudahnya.
class SplashPage extends StatefulWidget {
  final VoidCallback? saatSelesai;

  const SplashPage({super.key, this.saatSelesai});

  static const durasi = Duration(milliseconds: 1100);

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _kendali =
      AnimationController(vsync: this, duration: SplashPage.durasi)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) widget.saatSelesai?.call();
        });

  // 0-495 ms: ikon membesar sambil berputar ke posisi tegak
  late final _skalaIkon = _tahap(0, 0.45, Curves.easeOutBack);
  late final _putarIkon = _tahap(0, 0.45, Curves.easeOutCubic);
  late final _munculIkon = _tahap(0, 0.25, Curves.easeOut);
  // 440-900 ms: logo bergeser ke tengah, tulisan tersapu dari kiri
  late final _geser = _tahap(0.40, 0.75, Curves.easeInOutCubic);
  late final _sapuTulisan = _tahap(0.45, 0.82, Curves.easeOutCubic);
  // 900-1100 ms: logo utuh ditahan sebentar

  ImageStream? _aliran;
  ImageStreamListener? _pendengar;
  Timer? _cadangan;

  Animation<double> _tahap(double mulai, double akhir, Curve kurva) =>
      CurvedAnimation(
        parent: _kendali,
        curve: Interval(mulai, akhir, curve: kurva),
      );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_aliran != null) return;
    // Animasi menunggu gambar siap agar tahap "terbentuk" tidak terlewat.
    // Cadangan 400 ms: tetap jalan bila dekode lambat atau gagal.
    _pendengar = ImageStreamListener(
      (info, _) {
        info.dispose();
        _mulai();
      },
      onError: (_, __) => _mulai(),
    );
    _aliran = _logo.resolve(createLocalImageConfiguration(context))
      ..addListener(_pendengar!);
    _cadangan = Timer(const Duration(milliseconds: 400), _mulai);
  }

  void _mulai() {
    if (!mounted || _kendali.status != AnimationStatus.dismissed) return;
    _cadangan?.cancel();
    _kendali.forward();
  }

  @override
  void dispose() {
    _cadangan?.cancel();
    if (_pendengar != null) _aliran?.removeListener(_pendengar!);
    _kendali.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lebar = math.min(MediaQuery.sizeOf(context).width * 0.8, 420.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Ikon status bar gelap agar terlihat di atas latar putih
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: _latarSplash,
        body: Center(
          child: Semantics(
            label: 'Zenvora',
            image: true,
            child: SizedBox(
              width: lebar,
              height: lebar / _rasioLogo,
              child: AnimatedBuilder(
                animation: _kendali,
                builder: (context, _) => Transform.translate(
                  offset: Offset(lebar * _geserAwal * (1 - _geser.value), 0),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Opacity(
                        opacity: _munculIkon.value,
                        child: Transform.rotate(
                          angle: -0.5 * (1 - _putarIkon.value),
                          alignment: _pusatIkon,
                          child: Transform.scale(
                            scale: 0.4 + 0.6 * _skalaIkon.value,
                            alignment: _pusatIkon,
                            child: const ClipPath(
                              clipper: _PotonganLogo.ikon(),
                              child: _gambarLogo,
                            ),
                          ),
                        ),
                      ),
                      Opacity(
                        opacity: _sapuTulisan.value,
                        child: ClipPath(
                          clipper: _PotonganLogo.tulisan(_sapuTulisan.value),
                          child: _gambarLogo,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const _gambarLogo = Image(
  image: _logo,
  fit: BoxFit.fill,
  gaplessPlayback: true,
  excludeFromSemantics: true,
);

// Memotong satu gambar logo menjadi bagian ikon atau bagian tulisan.
// [sapuan] 0..1 = seberapa jauh tulisan sudah terlihat dari kiri.
class _PotonganLogo extends CustomClipper<Path> {
  final bool tulisan;
  final double sapuan;

  const _PotonganLogo.ikon()
      : tulisan = false,
        sapuan = 1;

  const _PotonganLogo.tulisan(this.sapuan) : tulisan = true;

  @override
  Path getClip(Size ukuran) {
    final batasTagline = ukuran.height * _garisTagline;
    final kiriAtas = ukuran.width * _batasIkonAtas;
    final kiriBawah = ukuran.width * _batasIkonBawah;

    if (!tulisan) {
      return Path()
        ..addRect(Rect.fromLTRB(0, 0, kiriAtas, batasTagline))
        ..addRect(Rect.fromLTRB(0, batasTagline, kiriBawah, ukuran.height));
    }

    final kanan = kiriBawah + (ukuran.width - kiriBawah) * sapuan;
    return Path()
      ..addRect(
          Rect.fromLTRB(kiriAtas, 0, math.max(kiriAtas, kanan), batasTagline))
      ..addRect(Rect.fromLTRB(kiriBawah, batasTagline, kanan, ukuran.height));
  }

  @override
  bool shouldReclip(_PotonganLogo lama) =>
      lama.tulisan != tulisan || lama.sapuan != sapuan;
}
