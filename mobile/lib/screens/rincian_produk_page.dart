import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../enums/keadaan_muat.dart';
import '../exceptions/galat_api.dart';
import '../models/produk.dart';
import '../providers/penyedia_katalog.dart';
import '../providers/penyedia_keranjang.dart';
import '../theme/zenvora_warna.dart';
import '../widgets/gambar_produk.dart';
import '../widgets/penanda_habis.dart';
import '../widgets/tampilan_galat.dart';

class RincianProdukPage extends StatefulWidget {
  final int idProduk;

  const RincianProdukPage({
    super.key,
    required this.idProduk,
  });

  @override
  State<RincianProdukPage> createState() => _RincianProdukPageState();
}

class _RincianProdukPageState extends State<RincianProdukPage> {
  KeadaanMuat _keadaan = KeadaanMuat.memuat;
  GalatApi? _galat;
  Produk? _produk;
  ProdukVarian? _varianTerpilih;
  int _kuantitas = 1;
  bool _sedangMenambahkan = false;

  int get _hargaAktif => _varianTerpilih?.harga ?? _produk?.harga ?? 0;
  int get _stokAktif => _varianTerpilih?.stok ?? _produk?.stok ?? 0;
  bool get _apakahHabisAktif {
    if (_produk == null) return true;
    if (_varianTerpilih != null) {
      return _varianTerpilih!.isHabis || !_produk!.tersedia;
    }
    return _produk!.isHabis;
  }

  @override
  void initState() {
    super.initState();
    _muatRincian();
  }

  Future<void> _muatRincian() async {
    setState(() {
      _keadaan = KeadaanMuat.memuat;
      _galat = null;
    });

    try {
      final p = await context.read<PenyediaKatalog>().rincian(widget.idProduk);
      if (mounted) {
        setState(() {
          _produk = p;
          if (p.varian.isNotEmpty) {
            _varianTerpilih = p.varian.first;
          }
          _keadaan = KeadaanMuat.berhasil;
        });
      }
    } on GalatApi catch (e) {
      if (mounted) {
        setState(() {
          _galat = e;
          _keadaan = KeadaanMuat.galat;
        });
      }
    }
  }

  Future<void> _tambahKeKeranjang() async {
    if (_produk == null || _produk!.isHabis) return;

    setState(() {
      _sedangMenambahkan = true;
    });

    try {
      await context.read<PenyediaKeranjang>().tambah(_produk!.id, _kuantitas);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '$_kuantitas x ${_produk!.nama} berhasil ditambahkan ke keranjang.'),
            backgroundColor: ZWarna.sukses,
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pop(context, true);
      }
    } on GalatApi catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.pesan),
            backgroundColor: ZWarna.galat,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _sedangMenambahkan = false;
        });
      }
    }
  }

  void _bukaZoomGambar(String? url) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(ZRadius.besar),
              child: Container(
                constraints: const BoxConstraints(maxHeight: 560),
                color: ZWarna.permukaanTinggi,
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: GambarProduk(
                      gambarUrl: url,
                      ukuranIkon: 80,
                      fit: BoxFit.contain,
                      warnaLatar: ZWarna.permukaanTinggi,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: Material(
                color: ZWarna.permukaan,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Tutup',
                  icon: const Icon(Icons.close_rounded, color: ZWarna.hitam),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatRupiah(num nominal) {
    final format =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);
    return format.format(nominal);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ZWarna.latar,
      appBar: AppBar(title: const Text('Detail Produk')),
      body: _bangunBadan(),
      bottomNavigationBar: _bangunNavigasiBawah(),
    );
  }

  Widget _bangunBadan() {
    if (_keadaan == KeadaanMuat.memuat) {
      return const Center(
        child: CircularProgressIndicator(color: ZWarna.oranye),
      );
    }

    if (_keadaan == KeadaanMuat.galat) {
      return TampilanGalat(
        galat: _galat ?? ServerException('Gagal memuat rincian produk'),
        saatCobaLagi: _muatRincian,
      );
    }

    final p = _produk!;
    final bool apakahHabis = p.isHabis;

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool duaKolom = constraints.maxWidth >= 820;

        final widgetFoto = GestureDetector(
          onTap: () => _bukaZoomGambar(p.gambarUrl),
          child: Container(
            height: duaKolom ? 460 : 310,
            width: double.infinity,
            decoration: BoxDecoration(
              color: ZWarna.permukaanTinggi,
              borderRadius: duaKolom
                  ? BorderRadius.circular(ZRadius.ekstra)
                  : BorderRadius.zero,
              border: duaKolom ? Border.all(color: ZWarna.batas) : null,
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                Positioned.fill(
                  child: GambarProduk(
                    gambarUrl: p.gambarUrl,
                    ukuranIkon: 80,
                    warnaLatar: ZWarna.permukaanTinggi,
                  ),
                ),
                if (apakahHabis)
                  const Positioned(
                    top: 16,
                    left: 16,
                    child: PenandaHabis(),
                  ),
                Positioned(
                  bottom: 14,
                  right: 14,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: ZWarna.permukaan.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(ZRadius.penuh),
                      border: Border.all(color: ZWarna.batas),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.zoom_in_rounded,
                            size: 15, color: ZWarna.charcoal),
                        SizedBox(width: 4),
                        Text(
                          'Perbesar',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: ZWarna.charcoal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );

        final widgetInfo = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: ZWarna.permukaan,
                borderRadius: BorderRadius.circular(
                    duaKolom ? ZRadius.ekstra : ZRadius.besar),
                border: Border.all(color: ZWarna.batas),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: ZWarna.oranyeLembut,
                          borderRadius: BorderRadius.circular(ZRadius.penuh),
                        ),
                        child: Text(
                          p.kategori,
                          style: const TextStyle(
                            color: ZWarna.oranyeGelap,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        p.merek,
                        style: const TextStyle(
                          color: ZWarna.teksSamar,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    p.nama,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: ZWarna.hitam,
                      height: 1.25,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 10),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      _formatRupiah(_hargaAktif),
                      key: ValueKey<int>(_hargaAktif),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: ZWarna.oranye,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                  if (p.varian.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    const Text(
                      'Pilihan Varian / Spesifikasi',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: ZWarna.hitam,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: p.varian.map((v) {
                        final bool terpilih = _varianTerpilih?.id == v.id;
                        final bool habis = v.isHabis;
                        return ChoiceChip(
                          showCheckmark: false,
                          selected: terpilih,
                          selectedColor: ZWarna.hitam,
                          backgroundColor: ZWarna.permukaan,
                          side: BorderSide(
                            color: terpilih ? ZWarna.hitam : ZWarna.batas,
                            width: terpilih ? 1.4 : 1,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(ZRadius.sedang),
                          ),
                          label: Text(
                            '${v.namaVarian}${habis ? ' (Habis)' : ''}',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight:
                                  terpilih ? FontWeight.w600 : FontWeight.w500,
                              color: terpilih
                                  ? ZWarna.putih
                                  : (habis
                                      ? ZWarna.teksNonaktif
                                      : ZWarna.charcoal),
                            ),
                          ),
                          onSelected: (selected) {
                            if (selected) {
                              setState(() {
                                _varianTerpilih = v;
                                if (_kuantitas > v.stok && v.stok > 0) {
                                  _kuantitas = v.stok;
                                }
                              });
                            }
                          },
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 18),
                  const Divider(height: 1, color: ZWarna.batas),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _itemSpesifikasi(
                        Icons.inventory_2_outlined,
                        'Sisa Stok',
                        _apakahHabisAktif ? 'HABIS' : '$_stokAktif unit',
                        _apakahHabisAktif ? ZWarna.galat : ZWarna.sukses,
                      ),
                      _itemSpesifikasi(
                        Icons.scale_outlined,
                        'Berat Fisik',
                        '${_varianTerpilih?.beratGram ?? p.beratGram} gram',
                        ZWarna.hitam,
                      ),
                      _itemSpesifikasi(
                        Icons.verified_user_outlined,
                        'Garansi Resmi',
                        '${p.garansiBulan} Bulan',
                        ZWarna.oranyeGelap,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(20),
              width: double.infinity,
              decoration: BoxDecoration(
                color: ZWarna.permukaan,
                borderRadius: BorderRadius.circular(
                    duaKolom ? ZRadius.ekstra : ZRadius.besar),
                border: Border.all(color: ZWarna.batas),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Deskripsi Produk',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: ZWarna.hitam,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    p.deskripsi != null && p.deskripsi!.trim().isNotEmpty
                        ? p.deskripsi!
                        : 'Deskripsi belum tersedia untuk produk ini.',
                    style: TextStyle(
                      fontSize: 14,
                      color:
                          p.deskripsi != null && p.deskripsi!.trim().isNotEmpty
                              ? ZWarna.teksSekunder
                              : ZWarna.teksSamar,
                      height: 1.55,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

        if (duaKolom) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 5, child: widgetFoto),
                    const SizedBox(width: 24),
                    Expanded(flex: 6, child: widgetInfo),
                  ],
                ),
              ),
            ),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              widgetFoto,
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: widgetInfo,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _itemSpesifikasi(
      IconData ikon, String label, String nilai, Color warnaNilai) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(ikon, size: 14, color: ZWarna.teksSamar),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: ZWarna.teksSamar,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            nilai,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: warnaNilai,
            ),
          ),
        ],
      ),
    );
  }

  Widget? _bangunNavigasiBawah() {
    if (_keadaan != KeadaanMuat.berhasil || _produk == null) return null;

    final bool apakahHabis = _apakahHabisAktif;
    final int stokTersedia = _stokAktif;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: ZWarna.permukaan,
        border: const Border(top: BorderSide(color: ZWarna.batas)),
        boxShadow: ZBayangan.mengambang,
      ),
      child: SafeArea(
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Row(
              children: [
                if (!apakahHabis) ...[
                  Container(
                    decoration: BoxDecoration(
                      color: ZWarna.permukaanTinggi,
                      border: Border.all(color: ZWarna.batas),
                      borderRadius: BorderRadius.circular(ZRadius.sedang + 2),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_rounded,
                              size: 18, color: ZWarna.hitam),
                          visualDensity: VisualDensity.compact,
                          onPressed: _kuantitas > 1
                              ? () => setState(() => _kuantitas--)
                              : null,
                        ),
                        SizedBox(
                          width: 28,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 160),
                            child: Text(
                              '$_kuantitas',
                              key: ValueKey<int>(_kuantitas),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: ZWarna.hitam,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_rounded,
                              size: 18, color: ZWarna.hitam),
                          visualDensity: VisualDensity.compact,
                          onPressed: _kuantitas < stokTersedia
                              ? () => setState(() => _kuantitas++)
                              : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: apakahHabis || _sedangMenambahkan
                        ? null
                        : _tambahKeKeranjang,
                    icon: _sedangMenambahkan
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: ZWarna.putih,
                            ),
                          )
                        : Icon(
                            apakahHabis
                                ? Icons.block_rounded
                                : Icons.shopping_bag_outlined,
                            size: 19,
                          ),
                    label: Text(
                      apakahHabis
                          ? 'Stok Tidak Tersedia'
                          : 'Tambah ke Keranjang',
                    ),
                    style: tombolUtama(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
