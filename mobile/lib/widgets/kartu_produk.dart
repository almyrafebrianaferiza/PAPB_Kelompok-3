import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/produk.dart';
import '../theme/zenvora_warna.dart';
import 'gambar_produk.dart';
import 'penanda_habis.dart';

class KartuProduk extends StatefulWidget {
  final Produk produk;
  final VoidCallback saatDiketuk;

  const KartuProduk({
    super.key,
    required this.produk,
    required this.saatDiketuk,
  });

  @override
  State<KartuProduk> createState() => _KartuProdukState();
}

class _KartuProdukState extends State<KartuProduk> {
  bool _sedangHover = false;
  bool _sedangDitekan = false;

  String _formatRupiah(num nominal) {
    final format =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);
    return format.format(nominal);
  }

  @override
  Widget build(BuildContext context) {
    final produk = widget.produk;
    final bool apakahHabis = produk.isHabis;
    final bool animasiAktif = !MediaQuery.disableAnimationsOf(context);
    final double skala = (_sedangDitekan && animasiAktif) ? 0.98 : 1.0;
    final double geserY = (_sedangHover && animasiAktif) ? -3.0 : 0.0;

    return MouseRegion(
      onEnter: (_) => setState(() => _sedangHover = true),
      onExit: (_) => setState(() {
        _sedangHover = false;
        _sedangDitekan = false;
      }),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _sedangDitekan = true),
        onTapCancel: () => setState(() => _sedangDitekan = false),
        onTapUp: (_) => setState(() => _sedangDitekan = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0.0, geserY, 0.0),
          decoration: BoxDecoration(
            color: ZWarna.permukaan,
            borderRadius: BorderRadius.circular(ZRadius.besar),
            border: Border.all(
              color: _sedangHover
                  ? ZWarna.oranye.withValues(alpha: 0.45)
                  : ZWarna.batas,
              width: 1,
            ),
            boxShadow: _sedangHover
                ? [
                    BoxShadow(
                      color: ZWarna.hitam.withValues(alpha: 0.09),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : ZBayangan.halus,
          ),
          clipBehavior: Clip.antiAlias,
          child: AnimatedScale(
            scale: skala,
            duration: const Duration(milliseconds: 110),
            curve: Curves.easeOut,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(ZRadius.besar),
                onTap: widget.saatDiketuk,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 11,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ColoredBox(
                            color: ZWarna.permukaanTinggi,
                            child: Opacity(
                              opacity: apakahHabis ? 0.55 : 1.0,
                              child: GambarProduk(
                                gambarUrl: produk.gambarUrl,
                                ukuranIkon: 42,
                                warnaLatar: ZWarna.permukaanTinggi,
                              ),
                            ),
                          ),
                          if (apakahHabis)
                            const Positioned(
                              top: 10,
                              left: 10,
                              child: PenandaHabis(),
                            )
                          else
                            Positioned(
                              top: 10,
                              left: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: ZWarna.permukaan
                                      .withValues(alpha: 0.92),
                                  borderRadius:
                                      BorderRadius.circular(ZRadius.penuh),
                                  border: Border.all(
                                      color: ZWarna.batas, width: 0.8),
                                ),
                                child: Text(
                                  'Sisa ${produk.stok}',
                                  style: const TextStyle(
                                    color: ZWarna.charcoal,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          Positioned(
                            top: 10,
                            right: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: ZWarna.oranyeLembut,
                                borderRadius:
                                    BorderRadius.circular(ZRadius.penuh),
                              ),
                              child: Text(
                                '${produk.garansiBulan} bln',
                                style: const TextStyle(
                                  color: ZWarna.oranyeGelap,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 9,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${produk.merek} • ${produk.kategori}',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: ZWarna.teksSamar,
                                letterSpacing: 0.1,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Expanded(
                              child: Text(
                                produk.nama,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: ZWarna.hitam,
                                  height: 1.28,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _formatRupiah(produk.harga),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: apakahHabis
                                    ? ZWarna.teksSamar
                                    : ZWarna.hitam,
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                const Icon(Icons.scale_outlined,
                                    size: 12, color: ZWarna.teksSamar),
                                const SizedBox(width: 4),
                                Text(
                                  '${produk.beratGram}g',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: ZWarna.teksSamar,
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  width: 26,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    color: apakahHabis
                                        ? ZWarna.permukaanTinggi
                                        : ZWarna.oranyeLembut,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 14,
                                    color: apakahHabis
                                        ? ZWarna.teksNonaktif
                                        : ZWarna.oranye,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
