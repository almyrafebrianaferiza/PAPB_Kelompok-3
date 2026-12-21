import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../enums/keadaan_muat.dart';
import '../exceptions/galat_api.dart';
import '../providers/penyedia_checkout.dart';
import '../providers/penyedia_keranjang.dart';
import '../theme/zenvora_warna.dart';
import '../widgets/gambar_produk.dart';
import '../widgets/tampilan_galat.dart';
import '../widgets/tampilan_kosong.dart';
import 'checkout_page.dart';

class KeranjangPage extends StatefulWidget {
  const KeranjangPage({super.key});

  @override
  State<KeranjangPage> createState() => _KeranjangPageState();
}

class _KeranjangPageState extends State<KeranjangPage> {
  bool _sedangMengubah = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<PenyediaKeranjang>().muat();
      context.read<PenyediaCheckout>().siapkanUntukOffline();
    });
  }

  Future<void> _ubahKuantitas(int idItem, int kuantitasBaru) async {
    if (kuantitasBaru <= 0) {
      _hapusItem(idItem);
      return;
    }

    setState(() => _sedangMengubah = true);

    try {
      await context.read<PenyediaKeranjang>().ubah(idItem, kuantitasBaru);
    } on GalatApi catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.pesan), backgroundColor: ZWarna.galat),
        );
      }
    } finally {
      if (mounted) setState(() => _sedangMengubah = false);
    }
  }

  Future<void> _hapusItem(int idItem) async {
    setState(() => _sedangMengubah = true);

    try {
      await context.read<PenyediaKeranjang>().hapus(idItem);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Item berhasil dihapus dari keranjang.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } on GalatApi catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.pesan), backgroundColor: ZWarna.galat),
        );
      }
    } finally {
      if (mounted) setState(() => _sedangMengubah = false);
    }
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
      appBar: AppBar(title: const Text('Keranjang Belanja')),
      body: Consumer<PenyediaKeranjang>(
        builder: (context, penyedia, _) => _bangunBadan(penyedia),
      ),
      bottomNavigationBar: Consumer<PenyediaKeranjang>(
        builder: (context, penyedia, _) =>
            _bangunBarCheckout(penyedia) ?? const SizedBox.shrink(),
      ),
    );
  }

  Widget _bangunBadan(PenyediaKeranjang penyedia) {
    if (penyedia.keadaan == KeadaanMuat.memuat) {
      return const Center(
        child: CircularProgressIndicator(color: ZWarna.oranye),
      );
    }

    if (penyedia.keadaan == KeadaanMuat.galat) {
      return TampilanGalat(
        galat:
            penyedia.galat ?? ServerException('Gagal memuat keranjang belanja'),
        saatCobaLagi: () => penyedia.muat(),
      );
    }

    final keranjang = penyedia.keranjang;
    if (keranjang == null || keranjang.item.isEmpty) {
      return TampilanKosong(
        ikon: Icons.shopping_bag_outlined,
        judul: 'Keranjang Masih Kosong',
        pesan:
            'Belum ada produk gadget atau aksesori dalam keranjang belanja Anda.',
        teksTombolAksi: 'Mulai Belanja',
        saatTombolDitekan: () => Navigator.pop(context),
      );
    }

    return RefreshIndicator(
      onRefresh: () => penyedia.muat(),
      color: ZWarna.oranye,
      backgroundColor: ZWarna.permukaan,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            itemCount: keranjang.item.length,
            separatorBuilder: (ctx, i) => const SizedBox(height: 12),
            itemBuilder: (ctx, i) {
              final item = keranjang.item[i];
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: ZWarna.permukaan,
                  borderRadius: BorderRadius.circular(ZRadius.besar),
                  border: Border.all(color: ZWarna.batas),
                  boxShadow: ZBayangan.halus,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 82,
                      height: 82,
                      decoration: BoxDecoration(
                        color: ZWarna.permukaanTinggi,
                        borderRadius: BorderRadius.circular(ZRadius.sedang),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: GambarProduk(
                        gambarUrl: item.gambarUrl,
                        ukuranIkon: 30,
                        warnaLatar: ZWarna.permukaanTinggi,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  item.nama,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: ZWarna.hitam,
                                    height: 1.3,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Hapus item',
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 32,
                                  minHeight: 32,
                                ),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 20,
                                  color: ZWarna.teksSamar,
                                ),
                                onPressed: _sedangMengubah
                                    ? null
                                    : () => _hapusItem(item.id),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _formatRupiah(item.hargaSatuan),
                            style: const TextStyle(
                              fontSize: 14.5,
                              color: ZWarna.oranye,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Subtotal: ${_formatRupiah(item.subtotalItem)} (${item.beratGramSatuan}g)',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: ZWarna.teksSamar,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            decoration: BoxDecoration(
                              color: ZWarna.permukaanTinggi,
                              border: Border.all(color: ZWarna.batas),
                              borderRadius:
                                  BorderRadius.circular(ZRadius.penuh),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                InkWell(
                                  borderRadius:
                                      BorderRadius.circular(ZRadius.penuh),
                                  onTap: _sedangMengubah
                                      ? null
                                      : () => _ubahKuantitas(
                                          item.id, item.jumlah - 1),
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    child: Icon(
                                      Icons.remove_rounded,
                                      size: 16,
                                      color: ZWarna.hitam,
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 28,
                                  child: AnimatedSwitcher(
                                    duration:
                                        const Duration(milliseconds: 160),
                                    child: Text(
                                      '${item.jumlah}',
                                      key: ValueKey<int>(item.jumlah),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: ZWarna.hitam,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                ),
                                InkWell(
                                  borderRadius:
                                      BorderRadius.circular(ZRadius.penuh),
                                  onTap: _sedangMengubah
                                      ? null
                                      : () => _ubahKuantitas(
                                          item.id, item.jumlah + 1),
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    child: Icon(
                                      Icons.add_rounded,
                                      size: 16,
                                      color: ZWarna.hitam,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget? _bangunBarCheckout(PenyediaKeranjang penyedia) {
    final keranjang = penyedia.keranjang;

    if (penyedia.keadaan != KeadaanMuat.berhasil ||
        keranjang == null ||
        keranjang.item.isEmpty) {
      return null;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: ZWarna.permukaan,
        border: const Border(top: BorderSide(color: ZWarna.batas)),
        boxShadow: ZBayangan.mengambang,
      ),
      child: SafeArea(
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Harga',
                      style: TextStyle(fontSize: 11.5, color: ZWarna.teksSamar),
                    ),
                    Text(
                      _formatRupiah(keranjang.subtotal),
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: ZWarna.hitam,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      '${keranjang.totalJumlah} item',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: ZWarna.teksSamar,
                      ),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  style: tombolUtama(penuh: false),
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (ctx) => const CheckoutPage(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: const Text('Checkout'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
