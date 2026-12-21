import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/zenvora_warna.dart';

class DataSlideBanner {
  final String label;
  final String judul;
  final String deskripsi;
  final String teksCta;
  final String gambarAsset;
  final Alignment posisiGambar;
  final String? kategoriTujuan;

  const DataSlideBanner({
    required this.label,
    required this.judul,
    required this.deskripsi,
    required this.teksCta,
    required this.gambarAsset,
    this.posisiGambar = Alignment.centerRight,
    this.kategoriTujuan,
  });
}

/// Carousel banner hero editorial dengan autoplay 4,5 detik, swipe manual,
/// pause saat disentuh, dan indikator pagination halus.
class HeroCarousel extends StatefulWidget {
  final List<DataSlideBanner> slides;
  final ValueChanged<String?>? saatCtaDitekan;
  final Duration jedaAutoplay;

  const HeroCarousel({
    super.key,
    required this.slides,
    this.saatCtaDitekan,
    this.jedaAutoplay = const Duration(milliseconds: 4500),
  });

  @override
  State<HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<HeroCarousel> {
  late final PageController _controller;
  Timer? _timer;
  int _indeksAktif = 0;
  bool _sedangDisentuh = false;

  @override
  void initState() {
    super.initState();
    _controller = PageController();
    _mulaiAutoplay();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _hentikanAutoplay();
    } else if (_timer == null && widget.slides.length > 1) {
      _mulaiAutoplay();
    }
  }

  @override
  void dispose() {
    _hentikanAutoplay();
    _controller.dispose();
    super.dispose();
  }

  void _mulaiAutoplay() {
    _hentikanAutoplay();
    if (widget.slides.length <= 1) return;
    _timer = Timer.periodic(widget.jedaAutoplay, (_) {
      if (!mounted || _sedangDisentuh || !_controller.hasClients) return;
      if (MediaQuery.disableAnimationsOf(context)) return;
      final berikutnya = (_indeksAktif + 1) % widget.slides.length;
      _controller.animateToPage(
        berikutnya,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _hentikanAutoplay() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.slides.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool layarLebar = constraints.maxWidth >= 680;
        final double tinggi = layarLebar ? 270 : 196;

        return Column(
          children: [
            Listener(
              onPointerDown: (_) => _sedangDisentuh = true,
              onPointerUp: (_) => _sedangDisentuh = false,
              onPointerCancel: (_) => _sedangDisentuh = false,
              child: Container(
                height: tinggi,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(ZRadius.ekstra),
                  boxShadow: ZBayangan.halus,
                ),
                clipBehavior: Clip.antiAlias,
                child: PageView.builder(
                  controller: _controller,
                  itemCount: widget.slides.length,
                  onPageChanged: (i) {
                    if (mounted) setState(() => _indeksAktif = i);
                  },
                  itemBuilder: (context, index) => _KartuSlide(
                    slide: widget.slides[index],
                    layarLebar: layarLebar,
                    saatCtaDitekan: widget.saatCtaDitekan == null
                        ? null
                        : () => widget
                            .saatCtaDitekan!(widget.slides[index].kategoriTujuan),
                  ),
                ),
              ),
            ),
            if (widget.slides.length > 1) ...[
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < widget.slides.length; i++)
                    GestureDetector(
                      onTap: () {
                        if (!_controller.hasClients) return;
                        _controller.animateToPage(
                          i,
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOutCubic,
                        );
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOut,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _indeksAktif ? 22 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: i == _indeksAktif
                              ? ZWarna.oranye
                              : ZWarna.batas,
                          borderRadius: BorderRadius.circular(ZRadius.penuh),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _KartuSlide extends StatelessWidget {
  final DataSlideBanner slide;
  final bool layarLebar;
  final VoidCallback? saatCtaDitekan;

  const _KartuSlide({
    required this.slide,
    required this.layarLebar,
    this.saatCtaDitekan,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFF171717)),
        Image.asset(
          slide.gambarAsset,
          fit: BoxFit.cover,
          alignment: slide.posisiGambar,
          errorBuilder: (_, __, ___) =>
              const ColoredBox(color: Color(0xFF171717)),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                const Color(0xFF171717).withValues(alpha: 0.92),
                const Color(0xFF171717).withValues(alpha: 0.68),
                const Color(0xFF171717).withValues(alpha: 0.12),
              ],
              stops: const [0.0, 0.52, 1.0],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.all(layarLebar ? 28 : 20),
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: layarLebar ? 440 : 280),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: ZWarna.oranye,
                      borderRadius: BorderRadius.circular(ZRadius.penuh),
                    ),
                    child: Text(
                      slide.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: ZWarna.putih,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  SizedBox(height: layarLebar ? 12 : 8),
                  Text(
                    slide.judul,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: ZWarna.putih,
                      fontSize: layarLebar ? 28 : 20,
                      height: 1.15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    slide.deskripsi,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: ZWarna.putih.withValues(alpha: 0.85),
                      fontSize: layarLebar ? 13 : 11.5,
                      height: 1.35,
                    ),
                  ),
                  SizedBox(height: layarLebar ? 16 : 12),
                  if (saatCtaDitekan != null)
                    Material(
                      color: ZWarna.putih,
                      borderRadius: BorderRadius.circular(ZRadius.penuh),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(ZRadius.penuh),
                        onTap: saatCtaDitekan,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: layarLebar ? 18 : 14,
                            vertical: layarLebar ? 9 : 7,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  slide.teksCta,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: ZWarna.hitam,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                size: 14,
                                color: ZWarna.oranye,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
