import 'dart:async';

import 'package:flutter/material.dart';

import '../enums/keadaan_muat.dart';
import '../exceptions/galat_api.dart';
import '../models/produk.dart';
import '../services/layanan_api.dart';
import '../services/layanan_favorit.dart';
import '../theme/zenvora_warna.dart';
import '../widgets/kartu_produk.dart';
import '../widgets/tampilan_galat.dart';
import '../widgets/tampilan_kosong.dart';
import 'rincian_produk_page.dart';
import 'keranjang_page.dart';
import 'halaman_favorit.dart';
import 'riwayat_pesanan_page.dart';

class KatalogPage extends StatefulWidget {
  final LayananApi layananApi;
  final LayananFavorit layananFavorit;

  const KatalogPage({
    super.key,
    required this.layananApi,
    this.layananFavorit = const LayananFavorit(),
  });

  @override
  State<KatalogPage> createState() => _KatalogPageState();
}

class _KatalogPageState extends State<KatalogPage> {
  KeadaanMuat _keadaan = KeadaanMuat.memuat;
  GalatApi? _galat;
  List<Produk> _daftarProduk = [];
  int _halaman = 1;
  bool _apakahMemuatLagi = false;
  bool _adaHalamanBerikutnya = true;
  // Nomor urut permintaan. Dipakai agar respons lama yang datang terlambat
  // tidak menimpa hasil filter/pencarian yang lebih baru.
  int _idPermintaan = 0;

  String _pencarian = '';
  String? _kategoriDipilih;
  Timer? _penundaPencarian;
  final TextEditingController _pengontrolCari = TextEditingController();
  final ScrollController _pengontrolGulir = ScrollController();

  int _jumlahItemKeranjang = 0;
  Set<int> _produkFavorit = {};
  bool _sedangMenyimpanFavorit = false;

  final List<String> _daftarKategori = [
    'Semua',
    'gadget',
    'laptop',
    'tv',
    'monitor',
    'tablet',
  ];

  // Brand pilihan ditampilkan sebagai pintasan pencarian.
  final List<Map<String, dynamic>> _daftarBrand = [
    {
      'nama': 'Samsung',
      'gambar': 'assets/images/samsung.png',
      'posisi': const Alignment(-0.65, 0),
    },
    {
      'nama': 'Apple',
      'gambar': 'assets/images/apple.png',
      'posisi': const Alignment(0.55, 0),
    },
    {
      'nama': 'ASUS',
      'gambar': 'assets/images/asus.png',
      'posisi': const Alignment(0.15, 0),
    },
    {
      'nama': 'Xiaomi',
      'gambar': 'assets/images/xiaomi.png',
      'posisi': const Alignment(0.8, 0),
    },
    {
      'nama': 'Lenovo',
      'gambar': 'assets/images/lenovo.png',
      'posisi': const Alignment(-0.15, 0),
    },
  ];

  @override
  void initState() {
    super.initState();
    _muatData(ulang: true);
    _muatJumlahKeranjang();
    _muatFavorit();
    _pengontrolGulir.addListener(_padaGulir);
  }

  @override
  void dispose() {
    _penundaPencarian?.cancel();
    _pengontrolCari.dispose();
    _pengontrolGulir.dispose();
    super.dispose();
  }

  void _padaGulir() {
    if (!_pengontrolGulir.hasClients) return;

    if (_pengontrolGulir.position.pixels >=
            _pengontrolGulir.position.maxScrollExtent - 200 &&
        !_apakahMemuatLagi &&
        _adaHalamanBerikutnya &&
        _keadaan == KeadaanMuat.berhasil) {
      _muatHalamanBerikutnya();
    }
  }

  Future<void> _muatJumlahKeranjang() async {
    try {
      final keranjang = await widget.layananApi.ambilKeranjang();
      if (mounted) {
        setState(() {
          _jumlahItemKeranjang = keranjang.totalJumlah;
        });
      }
    } on GalatApi catch (_) {
      // Lencana keranjang bersifat pelengkap. Bila gagal dimuat, angka lama
      // dikosongkan agar tidak menampilkan jumlah yang sudah tidak akurat.
      if (mounted) {
        setState(() {
          _jumlahItemKeranjang = 0;
        });
      }
    }
  }

  Future<void> _muatFavorit() async {
    try {
      final favorit = await widget.layananFavorit.ambilFavorit();
      if (mounted) {
        setState(() {
          _produkFavorit = favorit;
        });
      }
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Favorit gagal dimuat: $e'),
            backgroundColor: ZWarna.galat,
          ),
        );
      }
    }
  }

  Future<void> _ubahFavorit(int idProduk) async {
    if (_sedangMenyimpanFavorit) return;
    final disukai = !_produkFavorit.contains(idProduk);
    setState(() {
      _sedangMenyimpanFavorit = true;
    });

    try {
      await widget.layananFavorit.aturFavorit(idProduk, disukai);
      if (mounted) {
        setState(() {
          if (disukai) {
            _produkFavorit.add(idProduk);
          } else {
            _produkFavorit.remove(idProduk);
          }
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
          _sedangMenyimpanFavorit = false;
        });
      }
    }
  }

  Future<void> _muatData({bool ulang = false}) async {
    final idPermintaan = ++_idPermintaan;

    if (ulang) {
      setState(() {
        _keadaan = KeadaanMuat.memuat;
        _halaman = 1;
        _apakahMemuatLagi = false;
        _daftarProduk.clear();
        _galat = null;
      });
    }

    try {
      final respon = await widget.layananApi.daftarProduk(
        kategori: _kategoriDipilih,
        cari: _pencarian.isEmpty ? null : _pencarian,
        halaman: _halaman,
        perHalaman: 10,
      );

      if (!mounted || idPermintaan != _idPermintaan) return;
      setState(() {
        _daftarProduk = respon;
        _adaHalamanBerikutnya = respon.length >= 10;
        _keadaan = respon.isEmpty ? KeadaanMuat.kosong : KeadaanMuat.berhasil;
      });
    } on GalatApi catch (e) {
      if (!mounted || idPermintaan != _idPermintaan) return;
      setState(() {
        _galat = e;
        _keadaan = KeadaanMuat.galat;
      });
    }
  }

  Future<void> _muatHalamanBerikutnya() async {
    if (_apakahMemuatLagi || !_adaHalamanBerikutnya) return;

    final idPermintaan = _idPermintaan;
    setState(() {
      _apakahMemuatLagi = true;
    });

    final halamanBaru = _halaman + 1;
    try {
      final respon = await widget.layananApi.daftarProduk(
        kategori: _kategoriDipilih,
        cari: _pencarian.isEmpty ? null : _pencarian,
        halaman: halamanBaru,
        perHalaman: 10,
      );

      if (!mounted || idPermintaan != _idPermintaan) return;
      setState(() {
        _halaman = halamanBaru;
        _daftarProduk.addAll(respon);
        _adaHalamanBerikutnya = respon.length >= 10;
        _apakahMemuatLagi = false;
      });
    } on GalatApi catch (_) {
      if (!mounted || idPermintaan != _idPermintaan) return;
      setState(() {
        _apakahMemuatLagi = false;
      });
    }
  }

  void _padaPencarianDiubah(String nilai) {
    _penundaPencarian?.cancel();
    _penundaPencarian = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      setState(() {
        _pencarian = nilai.trim();
      });
      _muatData(ulang: true);
    });
  }

  void _cariBrand(String brand) {
    _pengontrolCari.text = brand;
    _padaPencarianDiubah(brand);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              'assets/images/logo-zenvora.png',
              width: 150,
              height: 150,
              fit: BoxFit.contain,
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite_border),
            tooltip: 'Produk Favorit',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (ctx) => HalamanFavorit(
                    layananApi: widget.layananApi,
                    layananFavorit: widget.layananFavorit,
                  ),
                ),
              );
              _muatFavorit();
            },
          ),
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: 'Riwayat Pesanan',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (ctx) =>
                      RiwayatPesananPage(layananApi: widget.layananApi),
                ),
              );
            },
          ),
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart_outlined),
                tooltip: 'Keranjang Belanja',
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (ctx) =>
                          KeranjangPage(layananApi: widget.layananApi),
                    ),
                  );
                  _muatJumlahKeranjang();
                },
              ),
              if (_jumlahItemKeranjang > 0)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: ZWarna.galat,
                      shape: BoxShape.circle,
                    ),
                    constraints:
                        const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      '$_jumlahItemKeranjang',
                      style: const TextStyle(
                        color: ZWarna.putih,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: ZWarna.permukaan,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _pengontrolCari,
              onChanged: _padaPencarianDiubah,
              style: const TextStyle(color: ZWarna.putih, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Cari gadget, spesifikasi, merk...',
                prefixIcon: const Icon(Icons.search, color: ZWarna.teksSamar),
                suffixIcon: _pengontrolCari.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear,
                            size: 18, color: ZWarna.teksSekunder),
                        onPressed: () {
                          _pengontrolCari.clear();
                          _padaPencarianDiubah('');
                          setState(() {});
                        },
                      )
                    : null,
                filled: true,
                fillColor: ZWarna.permukaanTinggi,
                hintStyle:
                    const TextStyle(color: ZWarna.teksSamar, fontSize: 14),
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(ZRadius.sedang),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Container(
            color: ZWarna.permukaan,
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _daftarKategori.length,
              separatorBuilder: (ctx, i) => const SizedBox(width: 8),
              itemBuilder: (ctx, i) {
                final kat = _daftarKategori[i];
                final bool terpilih =
                    (_kategoriDipilih == null && kat == 'Semua') ||
                        _kategoriDipilih == kat;

                return ChoiceChip(
                  label: Text(
                    kat == 'Semua'
                        ? kat
                        : '${kat[0].toUpperCase()}${kat.substring(1)}',
                  ),
                  selected: terpilih,
                  selectedColor: ZWarna.oranye,
                  backgroundColor: ZWarna.permukaanTinggi,
                  labelStyle: TextStyle(
                    color: terpilih ? ZWarna.hitam : ZWarna.teksSekunder,
                    fontSize: 12,
                    fontWeight: terpilih ? FontWeight.bold : FontWeight.w500,
                  ),
                  side: BorderSide(
                    color: terpilih ? ZWarna.oranye : ZWarna.batas,
                  ),
                  onSelected: (val) {
                    setState(() {
                      _kategoriDipilih = kat == 'Semua' ? null : kat;
                    });
                    _muatData(ulang: true);
                  },
                );
              },
            ),
          ),
          const Divider(height: 1, thickness: 0.5, color: ZWarna.batas),
          Expanded(child: _bangunKonten()),
        ],
      ),
    );
  }

  Widget _bangunBannerPromo() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final lebar = constraints.maxWidth;

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: AspectRatio(
            aspectRatio: 2,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.black,
                image: const DecorationImage(
                  image: AssetImage('assets/images/banner_produk.png'),
                  fit: BoxFit.cover,
                  alignment: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: ZWarna.oranye.withValues(alpha: 0.16),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: lebar > 600 ? lebar * 0.45 : lebar * 0.65,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'WELCOME TO ZENVORĀ',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Upgrade Your\nDigital Lifestyle',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          height: 1.15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Temukan teknologi yang mendukung aktivitasmu.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _bangunBrandPilihan() {
    const ukuranKartu = 140.0;

    Widget buatKartuBrand(int index) {
      final brand = _daftarBrand[index];
      return InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _cariBrand(brand['nama'] as String),
        child: SizedBox(
          width: ukuranKartu,
          height: ukuranKartu,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  brand['gambar'] as String,
                  fit: BoxFit.cover,
                  alignment: brand['posisi'] as Alignment,
                  errorBuilder: (context, error, stackTrace) =>
                      const ColoredBox(color: ZWarna.permukaanTinggi),
                ),
                Align(
                  alignment: Alignment.bottomLeft,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 11),
                    child: Text(
                      brand['nama'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        shadows: [
                          Shadow(
                            color: Colors.black54,
                            blurRadius: 8,
                            offset: Offset(0, 1),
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
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Text(
            'Jelajahi Brand',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: ZWarna.putih,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Temukan perangkat favoritmu',
            textAlign: TextAlign.center,
            style: TextStyle(color: ZWarna.teksSekunder, fontSize: 11),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              const jarak = 12.0;
              final lebarSemuaKartu =
                  _daftarBrand.length * ukuranKartu +
                  (_daftarBrand.length - 1) * jarak;

              if (lebarSemuaKartu <= constraints.maxWidth) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var index = 0; index < _daftarBrand.length; index++) ...[
                      if (index > 0) const SizedBox(width: jarak),
                      buatKartuBrand(index),
                    ],
                  ],
                );
              }

              return SizedBox(
                height: ukuranKartu,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _daftarBrand.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: jarak),
                  itemBuilder: (context, index) => buatKartuBrand(index),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _bangunKeunggulanLayanan() {
    const keunggulan = [
      (
        ikon: Icons.workspace_premium_outlined,
        judul: 'Garansi Original',
        keterangan: '100% produk resmi & berkualitas',
      ),
      (
        ikon: Icons.local_shipping_outlined,
        judul: 'Pengiriman Cepat',
        keterangan: 'Dikirim dengan jasa ekspedisi terpercaya',
      ),
      (
        ikon: Icons.security_outlined,
        judul: 'Pembayaran Aman',
        keterangan:
            'Transaksi yang praktis & cepat',
      ),
    ];

    Widget buatKartu(int index, {required double lebar}) {
      return Container(
        width: lebar,
        height: 90,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
        decoration: BoxDecoration(
          color: const Color.fromARGB(255, 14, 14, 14),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color.fromARGB(255, 253, 117, 6)),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color.fromARGB(255, 255, 230, 163),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                keunggulan[index].ikon,
                color: const Color.fromARGB(255, 233, 111, 11),
                size: 19,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    keunggulan[index].judul,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color.fromARGB(255, 253, 253, 253),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    keunggulan[index].keterangan,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color.fromARGB(255, 248, 247, 247),
                      fontSize: 9,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 760) {
          return SizedBox(
            height: 90,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              scrollDirection: Axis.horizontal,
              itemCount: keunggulan.length,
              separatorBuilder: (context, index) => const SizedBox(width: 10),
              itemBuilder: (context, index) => buatKartu(index, lebar: 270),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Row(
            children: [
              for (var index = 0; index < keunggulan.length; index++) ...[
                if (index > 0) const SizedBox(width: 12),
                Expanded(child: buatKartu(index, lebar: double.infinity)),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _judulBagian(
    String judul,
    String subjudul, {
    bool rataTengah = false,
  }) {
    return Column(
      crossAxisAlignment:
          rataTengah ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Text(
          judul,
          textAlign: rataTengah ? TextAlign.center : TextAlign.start,
          style: const TextStyle(
            color: ZWarna.putih,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subjudul,
          textAlign: rataTengah ? TextAlign.center : TextAlign.start,
          style: const TextStyle(
            color: ZWarna.teksSekunder,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  // Banner dan brand tetap ditampilkan walaupun API sedang loading,
  // gagal merespons, atau belum memiliki produk.
  Widget _bangunKonten() {
    final bool tampilkanBeranda =
        _pencarian.isEmpty && _kategoriDipilih == null;

    return RefreshIndicator(
      onRefresh: () async {
        await _muatData(ulang: true);
        await _muatJumlahKeranjang();
      },
      color: ZWarna.oranye,
      child: CustomScrollView(
        controller: _pengontrolGulir,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (tampilkanBeranda) ...[
            SliverToBoxAdapter(child: _bangunBannerPromo()),
            SliverToBoxAdapter(child: _bangunKeunggulanLayanan()),
            SliverToBoxAdapter(child: _bangunBrandPilihan()),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                child: _judulBagian(
                  'Produk Pilihan',
                  'Pilihan perangkat untuk kebutuhan digitalmu',
                  rataTengah: true,
                ),
              ),
            ),
          ] else
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: _judulBagian(
                  'Hasil Produk',
                  '${_daftarProduk.length} produk ditampilkan',
                ),
              ),
            ),

          // Kondisi loading, error, dan kosong ditampilkan di bawah banner.
          if (_keadaan == KeadaanMuat.memuat && _daftarProduk.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: CircularProgressIndicator(color: ZWarna.oranye),
              ),
            )
          else if (_keadaan == KeadaanMuat.galat && _daftarProduk.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: TampilanGalat(
                  galat: _galat ?? ServerException('Terjadi kesalahan sistem'),
                  saatCobaLagi: () => _muatData(ulang: true),
                ),
              ),
            )
          else if (_daftarProduk.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: TampilanKosong(
                  ikon: Icons.devices_outlined,
                  judul: 'Tidak Ada Produk Ditemukan',
                  pesan:
                      'Coba ubah kata kunci pencarian atau pilih kategori lain.',
                  teksTombolAksi: 'Reset Filter',
                  saatTombolDitekan: () {
                    _pengontrolCari.clear();
                    setState(() {
                      _pencarian = '';
                      _kategoriDipilih = null;
                    });
                    _muatData(ulang: true);
                  },
                ),
              ),
            )
          else ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.62,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) {
                    if (i >= _daftarProduk.length) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(
                            color: ZWarna.oranye,
                            strokeWidth: 2,
                          ),
                        ),
                      );
                    }

                    final prod = _daftarProduk[i];
                    return KartuProduk(
                      produk: prod,
                      disukai: _produkFavorit.contains(prod.id),
                      saatFavoritDiketuk: () => _ubahFavorit(prod.id),
                      saatDiketuk: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (c) => RincianProdukPage(
                              idProduk: prod.id,
                              layananApi: widget.layananApi,
                            ),
                          ),
                        );
                        _muatJumlahKeranjang();
                      },
                    );
                  },
                  childCount:
                      _daftarProduk.length + (_apakahMemuatLagi ? 2 : 0),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
