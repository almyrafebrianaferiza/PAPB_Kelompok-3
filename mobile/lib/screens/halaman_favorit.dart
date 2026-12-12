import 'package:flutter/material.dart';

import '../models/produk.dart';
import '../services/layanan_api.dart';
import '../services/layanan_favorit.dart';
import '../theme/zenvora_warna.dart';
import '../widgets/kartu_produk.dart';
import '../widgets/tampilan_kosong.dart';
import 'rincian_produk_page.dart';

class HalamanFavorit extends StatefulWidget {
  final LayananApi layananApi;
  final LayananFavorit layananFavorit;

  const HalamanFavorit({
    super.key,
    required this.layananApi,
    required this.layananFavorit,
  });

  @override
  State<HalamanFavorit> createState() => _HalamanFavoritState();
}

class _HalamanFavoritState extends State<HalamanFavorit> {
  List<Produk> _daftarProduk = [];
  bool _sedangMemuat = true;
  bool _sedangMenyimpan = false;
  String? _pesanGalat;

  @override
  void initState() {
    super.initState();
    _muatFavorit();
  }

  Future<void> _muatFavorit() async {
    setState(() {
      _sedangMemuat = true;
      _pesanGalat = null;
    });

    try {
      final ids = await widget.layananFavorit.ambilFavorit();
      final produk = await Future.wait(
        ids.map(widget.layananApi.rincianProduk),
      );
      if (mounted) {
        setState(() {
          _daftarProduk = produk;
          _sedangMemuat = false;
        });
      }
    } on Exception catch (e) {
      if (mounted) {
        setState(() {
          _pesanGalat = e.toString();
          _sedangMemuat = false;
        });
      }
    }
  }

  Future<void> _hapusFavorit(int idProduk) async {
    if (_sedangMenyimpan) return;
    setState(() {
      _sedangMenyimpan = true;
    });

    try {
      await widget.layananFavorit.aturFavorit(idProduk, false);
      if (mounted) {
        setState(() {
          _daftarProduk.removeWhere((produk) => produk.id == idProduk);
        });
      }
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Favorit gagal diperbarui: $e'),
            backgroundColor: ZWarna.galat,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _sedangMenyimpan = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Produk Favorit')),
      body: _bangunIsi(),
    );
  }

  Widget _bangunIsi() {
    if (_sedangMemuat) {
      return const Center(
        child: CircularProgressIndicator(color: ZWarna.oranye),
      );
    }

    if (_pesanGalat != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: ZWarna.galat, size: 48),
              const SizedBox(height: 12),
              Text(
                'Favorit gagal dimuat: $_pesanGalat',
                textAlign: TextAlign.center,
                style: const TextStyle(color: ZWarna.teksSekunder),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _muatFavorit,
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (_daftarProduk.isEmpty) {
      return const TampilanKosong(
        ikon: Icons.favorite_border,
        judul: 'Belum Ada Produk Favorit',
        pesan: 'Tekan ikon hati pada produk untuk menyimpannya di sini.',
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.62,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: _daftarProduk.length,
      itemBuilder: (context, index) {
        final produk = _daftarProduk[index];
        return KartuProduk(
          produk: produk,
          disukai: true,
          saatFavoritDiketuk: () => _hapusFavorit(produk.id),
          saatDiketuk: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => RincianProdukPage(
                  idProduk: produk.id,
                  layananApi: widget.layananApi,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
