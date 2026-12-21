import 'package:flutter/material.dart';

import '../theme/zenvora_warna.dart';

/// Placeholder kartu produk skeleton saat data sedang dimuat.
/// Menghindari layout jump dan spinner besar di tengah layar.
class KerangkaProdukGrid extends StatefulWidget {
  final int jumlah;
  final int jumlahKolom;

  const KerangkaProdukGrid({
    super.key,
    this.jumlah = 6,
    this.jumlahKolom = 2,
  });

  @override
  State<KerangkaProdukGrid> createState() => _KerangkaProdukGridState();
}

class _KerangkaProdukGridState extends State<KerangkaProdukGrid>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final warna = Color.lerp(
          const Color(0xFFEDEDEA),
          const Color(0xFFF6F6F3),
          _controller.value,
        )!;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: widget.jumlahKolom,
            childAspectRatio: 0.66,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: widget.jumlah,
          itemBuilder: (_, __) => _KartuSkeleton(warna: warna),
        );
      },
    );
  }
}

class _KartuSkeleton extends StatelessWidget {
  final Color warna;

  const _KartuSkeleton({required this.warna});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: ZWarna.permukaan,
        borderRadius: BorderRadius.circular(ZRadius.besar),
        border: Border.all(color: ZWarna.batas),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1.15,
            child: ColoredBox(color: warna),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Kotak(warna: warna, lebar: 64, tinggi: 10),
                const SizedBox(height: 8),
                _Kotak(warna: warna, lebar: double.infinity, tinggi: 13),
                const SizedBox(height: 5),
                _Kotak(warna: warna, lebar: 104, tinggi: 13),
                const SizedBox(height: 12),
                _Kotak(warna: warna, lebar: 88, tinggi: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Kotak extends StatelessWidget {
  final Color warna;
  final double lebar;
  final double tinggi;

  const _Kotak({
    required this.warna,
    required this.lebar,
    required this.tinggi,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: lebar,
      height: tinggi,
      decoration: BoxDecoration(
        color: warna,
        borderRadius: BorderRadius.circular(6),
      ),
    );
  }
}
