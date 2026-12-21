import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/penyedia_keranjang.dart';
import '../theme/zenvora_warna.dart';

/// Item menu navigasi bawah Zenvorā.
class _ItemNavigasi {
  final String label;
  final IconData ikon;
  final bool tampilkanBadgeKeranjang;

  const _ItemNavigasi({
    required this.label,
    required this.ikon,
    this.tampilkanBadgeKeranjang = false,
  });
}

/// Bottom Navigation Bar animasi sesuai DESIGN_ZENVORA.md:
/// 4 menu utama (Beranda, Pesanan, Keranjang, Akun) dengan indikator
/// `#FFF0E8` yang meluncur halus, skala ikon `1.0 → 1.08 → 1.0`,
/// transisi warna 220 ms, dan badge Keranjang reaktif dari
/// `PenyediaKeranjang.totalItem`.
class NavigasiBawahZenvora extends StatefulWidget {
  final int indeksAktif;
  final ValueChanged<int> saatDipilih;

  const NavigasiBawahZenvora({
    super.key,
    required this.indeksAktif,
    required this.saatDipilih,
  });

  @override
  State<NavigasiBawahZenvora> createState() => _NavigasiBawahZenvoraState();
}

class _NavigasiBawahZenvoraState extends State<NavigasiBawahZenvora>
    with SingleTickerProviderStateMixin {
  static const Color _warnaNonaktif = Color(0xFF999999);
  static const Duration _durasiIndikator = Duration(milliseconds: 280);
  static const Duration _durasiWarna = Duration(milliseconds: 220);

  static const List<_ItemNavigasi> _daftarItem = [
    _ItemNavigasi(label: 'Beranda', ikon: Icons.home_outlined),
    _ItemNavigasi(label: 'Pesanan', ikon: Icons.inventory_2_outlined),
    _ItemNavigasi(
      label: 'Keranjang',
      ikon: Icons.shopping_bag_outlined,
      tampilkanBadgeKeranjang: true,
    ),
    _ItemNavigasi(label: 'Akun', ikon: Icons.person_outline_rounded),
  ];

  late final AnimationController _pengontrolSkala;
  late final Animation<double> _animasiSkala;
  int _indeksAnimasi = 0;

  @override
  void initState() {
    super.initState();
    _indeksAnimasi = widget.indeksAktif;
    _pengontrolSkala = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _animasiSkala = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.08)
            .chain(CurveTween(curve: Curves.easeInOutCubic)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.08, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOutCubic)),
        weight: 50,
      ),
    ]).animate(_pengontrolSkala);
  }

  @override
  void didUpdateWidget(covariant NavigasiBawahZenvora oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.indeksAktif != widget.indeksAktif) {
      _indeksAnimasi = widget.indeksAktif;
      _jalankanBounce();
    }
  }

  void _jalankanBounce() {
    if (!mounted || MediaQuery.disableAnimationsOf(context)) return;
    _pengontrolSkala.forward(from: 0);
  }

  @override
  void dispose() {
    _pengontrolSkala.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool animasiAktif = !MediaQuery.disableAnimationsOf(context);
    final int jumlah = _daftarItem.length;
    final int indeks = widget.indeksAktif.clamp(0, jumlah - 1);
    final double alignmentX = jumlah <= 1 ? 0 : -1.0 + (2.0 * indeks / (jumlah - 1));

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Container(
              height: 68,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              decoration: BoxDecoration(
                color: ZWarna.permukaan,
                borderRadius: BorderRadius.circular(ZRadius.ekstra),
                border: Border.all(color: ZWarna.batas, width: 1),
                boxShadow: [
                  BoxShadow(
                    color: ZWarna.hitam.withValues(alpha: 0.08),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  // Indikator aktif oranye lembut yang bergerak halus mengikuti menu
                  AnimatedAlign(
                    duration: animasiAktif ? _durasiIndikator : Duration.zero,
                    curve: Curves.easeInOutCubic,
                    alignment: Alignment(alignmentX, 0),
                    child: FractionallySizedBox(
                      widthFactor: 1 / jumlah,
                      heightFactor: 1,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: ZWarna.oranyeLembut,
                            borderRadius: BorderRadius.circular(ZRadius.besar - 2),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < jumlah; i++)
                        Expanded(
                          child: _TombolNavigasi(
                            item: _daftarItem[i],
                            aktif: i == indeks,
                            animasiAktif: animasiAktif,
                            durasiWarna: _durasiWarna,
                            warnaNonaktif: _warnaNonaktif,
                            skala: i == _indeksAnimasi && animasiAktif
                                ? _animasiSkala
                                : null,
                            saatDitekan: () {
                              if (i == indeks) {
                                _indeksAnimasi = i;
                                _jalankanBounce();
                              }
                              widget.saatDipilih(i);
                            },
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TombolNavigasi extends StatelessWidget {
  final _ItemNavigasi item;
  final bool aktif;
  final bool animasiAktif;
  final Duration durasiWarna;
  final Color warnaNonaktif;
  final Animation<double>? skala;
  final VoidCallback saatDitekan;

  const _TombolNavigasi({
    required this.item,
    required this.aktif,
    required this.animasiAktif,
    required this.durasiWarna,
    required this.warnaNonaktif,
    required this.skala,
    required this.saatDitekan,
  });

  @override
  Widget build(BuildContext context) {
    final Color warnaTarget = aktif ? ZWarna.hitam : warnaNonaktif;

    Widget bangunIkon(Color warna) {
      final ikonWidget = Icon(item.ikon, size: 22, color: warna);
      final Widget ikonBerSkala = skala != null
          ? ScaleTransition(scale: skala!, child: ikonWidget)
          : ikonWidget;

      if (!item.tampilkanBadgeKeranjang) return ikonBerSkala;

      return Stack(
        clipBehavior: Clip.none,
        children: [
          ikonBerSkala,
          Selector<PenyediaKeranjang, int>(
            selector: (_, k) => k.totalItem,
            builder: (_, totalItem, __) {
              if (totalItem <= 0) return const SizedBox.shrink();
              return Positioned(
                top: -5,
                right: -9,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1),
                  constraints:
                      const BoxConstraints(minWidth: 16, minHeight: 16),
                  decoration: BoxDecoration(
                    color: ZWarna.oranye,
                    borderRadius: BorderRadius.circular(ZRadius.penuh),
                    border: Border.all(
                      color: aktif ? ZWarna.oranyeLembut : ZWarna.permukaan,
                      width: 1.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    totalItem > 99 ? '99+' : '$totalItem',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: ZWarna.putih,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(ZRadius.besar - 2),
        onTap: saatDitekan,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: 24,
                child: Center(
                  child: TweenAnimationBuilder<Color?>(
                    tween: ColorTween(end: warnaTarget),
                    duration: animasiAktif ? durasiWarna : Duration.zero,
                    curve: Curves.easeInOutCubic,
                    builder: (_, warna, __) =>
                        bangunIkon(warna ?? warnaTarget),
                  ),
                ),
              ),
              const SizedBox(height: 3),
              AnimatedDefaultTextStyle(
                duration: animasiAktif ? durasiWarna : Duration.zero,
                curve: Curves.easeInOutCubic,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10.5,
                  height: 1.15,
                  fontWeight: aktif ? FontWeight.w600 : FontWeight.w500,
                  color: warnaTarget,
                ),
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
