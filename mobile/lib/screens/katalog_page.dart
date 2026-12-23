import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../enums/keadaan_muat.dart';
import '../exceptions/galat_api.dart';
import '../providers/penyedia_auth.dart';
import '../providers/penyedia_katalog.dart';
import '../providers/penyedia_keranjang.dart';
import '../theme/zenvora_warna.dart';
import '../widgets/header_bagian.dart';
import '../widgets/hero_carousel.dart';
import '../widgets/kartu_produk.dart';
import '../widgets/kerangka_memuat.dart';
import '../widgets/logo_zenvora.dart';
import '../widgets/navigasi_bawah_zenvora.dart';
import '../widgets/tampilan_galat.dart';
import '../widgets/tampilan_kosong.dart';
import 'akun_page.dart';
import 'keranjang_page.dart';
import 'rincian_produk_page.dart';
import 'riwayat_pesanan_page.dart';

class KatalogPage extends StatefulWidget {
  const KatalogPage({super.key});

  @override
  State<KatalogPage> createState() => _KatalogPageState();
}

class _KatalogPageState extends State<KatalogPage> {
  Timer? _penundaPencarian;
  final TextEditingController _pengontrolCari = TextEditingController();
  final ScrollController _pengontrolGulir = ScrollController();
  int _indeksNavigasi = 0;

  /// Daftar kategori katalog menggunakan aset PNG di `assets/images/categories/`.
  /// Kategori "Semua" tidak memiliki file PNG di folder tersebut sehingga tetap
  /// memakai ikon grid outline.
  static const List<({String? nilai, String label, IconData ikon, String? gambarAsset})>
      _daftarKategori = [
    (
      nilai: null,
      label: 'Semua',
      ikon: Icons.grid_view_rounded,
      gambarAsset: null,
    ),
    (
      nilai: 'gadget',
      label: 'Gadget',
      ikon: Icons.smartphone_rounded,
      gambarAsset: 'assets/images/categories/gadget.png',
    ),
    (
      nilai: 'laptop',
      label: 'Laptop',
      ikon: Icons.laptop_mac_rounded,
      gambarAsset: 'assets/images/categories/laptop.png',
    ),
    (
      nilai: 'tv',
      label: 'TV',
      ikon: Icons.tv_rounded,
      gambarAsset: 'assets/images/categories/tv.png',
    ),
    (
      nilai: 'monitor',
      label: 'Monitor',
      ikon: Icons.monitor_rounded,
      gambarAsset: 'assets/images/categories/monitor.png',
    ),
    (
      nilai: 'tablet',
      label: 'Tablet',
      ikon: Icons.tablet_mac_rounded,
      gambarAsset: 'assets/images/categories/tablet.png',
    ),
  ];

  static const List<DataSlideBanner> _slidesHero = [
    DataSlideBanner(
      label: 'NEW ARRIVALS',
      judul: 'Upgrade Your\nDigital Lifestyle',
      deskripsi: 'Temukan perangkat resmi terbaik untuk mendukung aktivitasmu.',
      teksCta: 'Belanja Sekarang',
      gambarAsset: 'assets/images/banner_produk.png',
      posisiGambar: Alignment.centerRight,
      kategoriTujuan: null,
    ),
    DataSlideBanner(
      label: 'FLAGSHIP SERIES',
      judul: 'Performa & Gaya\nDalam Genggaman',
      deskripsi: 'Koleksi smartphone & wearable unggulan dengan garansi resmi.',
      teksCta: 'Lihat Gadget',
      gambarAsset: 'assets/images/samsung.png',
      posisiGambar: Alignment.center,
      kategoriTujuan: 'gadget',
    ),
    DataSlideBanner(
      label: 'WORK & CREATE',
      judul: 'Laptop Tipis,\nTenaga Maksimal',
      deskripsi: 'Pilihan laptop produktivitas dan kreatif untuk setiap kebutuhan.',
      teksCta: 'Jelajahi Laptop',
      gambarAsset: 'assets/images/asus.png',
      posisiGambar: Alignment.center,
      kategoriTujuan: 'laptop',
    ),
  ];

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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<PenyediaKatalog>().muatData(ulang: true);
      context.read<PenyediaKeranjang>().muatDiam();
    });
    _pengontrolGulir.addListener(_padaGulir);
  }

  @override
  void dispose() {
    _penundaPencarian?.cancel();
    _pengontrolCari.dispose();
    _pengontrolGulir.dispose();
    super.dispose();
  }

  Future<void> _konfirmasiKeluar() async {
    final auth = context.read<PenyediaAuth>();
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Anda perlu masuk lagi untuk berbelanja.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal',
                style: TextStyle(color: ZWarna.teksSekunder)),
          ),
          TextButton(
            key: const Key('tombol-keluar-ya'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar',
                style: TextStyle(
                    color: ZWarna.galat, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (yakin == true) await auth.keluar();
  }

  Future<void> _tanganiPilihNavigasi(int indeks) async {
    if (indeks == 0) {
      if (_indeksNavigasi != 0) setState(() => _indeksNavigasi = 0);
      if (_pengontrolGulir.hasClients && _pengontrolGulir.offset > 0) {
        await _pengontrolGulir.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );
      }
      return;
    }

    setState(() => _indeksNavigasi = indeks);

    if (indeks == 1) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (ctx) => const RiwayatPesananPage()),
      );
    } else if (indeks == 2) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (ctx) => const KeranjangPage()),
      );
    } else if (indeks == 3) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (ctx) => const AkunPage()),
      );
    }

    if (mounted) {
      setState(() => _indeksNavigasi = 0);
    }
  }

  Future<void> _tampilkanLembarNotifikasi() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: ZWarna.permukaan,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(ZRadius.ekstra + 4),
        ),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ZWarna.batas,
                    borderRadius: BorderRadius.circular(ZRadius.penuh),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Row(
                children: [
                  Icon(
                    Icons.notifications_none_rounded,
                    color: ZWarna.hitam,
                    size: 22,
                  ),
                  SizedBox(width: 10),
                  Text(
                    'Notifikasi',
                    style: TextStyle(
                      color: ZWarna.hitam,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                decoration: BoxDecoration(
                  color: ZWarna.latar,
                  borderRadius: BorderRadius.circular(ZRadius.besar),
                  border: Border.all(color: ZWarna.batas),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: const BoxDecoration(
                        color: ZWarna.oranyeLembut,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.notifications_off_outlined,
                        size: 28,
                        color: ZWarna.oranye,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Belum Ada Notifikasi',
                      style: TextStyle(
                        color: ZWarna.hitam,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Pembaruan status pesanan dan pembayaran akan muncul melalui notifikasi perangkat Anda.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: ZWarna.teksSamar,
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                style: tombolUtama(),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Tutup'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _padaGulir() {
    if (!_pengontrolGulir.hasClients) return;
    final katalog = context.read<PenyediaKatalog>();

    if (_pengontrolGulir.position.pixels >=
            _pengontrolGulir.position.maxScrollExtent - 200 &&
        !katalog.apakahMemuatLagi &&
        katalog.adaHalamanBerikutnya &&
        katalog.keadaan == KeadaanMuat.berhasil) {
      katalog.muatHalamanBerikutnya();
    }
  }

  void _padaPencarianDiubah(String nilai) {
    setState(() {});
    _penundaPencarian?.cancel();
    _penundaPencarian = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      final katalog = context.read<PenyediaKatalog>();
      katalog.aturPencarian(nilai);
      katalog.muatData(ulang: true);
    });
  }

  void _pilihKategori(String? kategori) {
    final katalog = context.read<PenyediaKatalog>();
    katalog.aturKategori(kategori);
    katalog.muatData(ulang: true);
  }

  void _cariBrand(String brand) {
    _pengontrolCari.text = brand;
    _padaPencarianDiubah(brand);
  }

  int _jumlahKolom(double lebar) {
    if (lebar >= 1020) return 4;
    if (lebar >= 660) return 3;
    return 2;
  }

  double _rasioKartu(double lebar) {
    if (lebar >= 1020) return 0.72;
    if (lebar >= 660) return 0.68;
    return 0.63;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ZWarna.latar,
      appBar: AppBar(
        toolbarHeight: 68,
        title: const LogoZenvoraGambar(tinggi: 48),
        actions: [
          IconButton(
            key: const Key('tombol-notifikasi'),
            icon: const Icon(Icons.notifications_none_rounded, size: 23),
            tooltip: 'Notifikasi',
            color: ZWarna.charcoal,
            onPressed: _tampilkanLembarNotifikasi,
          ),
          if (context.read<PenyediaAuth?>() != null)
            IconButton(
              key: const Key('tombol-keluar'),
              icon: const Icon(Icons.logout_rounded, size: 22),
              tooltip: 'Keluar',
              color: ZWarna.charcoal,
              onPressed: _konfirmasiKeluar,
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: ZWarna.gradienLatarKatalog,
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: TextField(
                    controller: _pengontrolCari,
                    onChanged: _padaPencarianDiubah,
                    style: const TextStyle(color: ZWarna.hitam, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Cari gadget, spesifikasi, merk...',
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: ZWarna.teksSamar,
                        size: 21,
                      ),
                      suffixIcon: _pengontrolCari.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: ZWarna.teksSamar,
                              ),
                              onPressed: () {
                                _pengontrolCari.clear();
                                _padaPencarianDiubah('');
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: ZWarna.permukaan,
                      hintStyle: const TextStyle(
                        color: ZWarna.teksSamar,
                        fontSize: 13.5,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          vertical: 12, horizontal: 16),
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
                        borderSide:
                            const BorderSide(color: ZWarna.oranye, width: 1.4),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Consumer<PenyediaKatalog>(
                builder: (context, katalog, _) => _bangunKonten(katalog),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigasiBawahZenvora(
        indeksAktif: _indeksNavigasi,
        saatDipilih: _tanganiPilihNavigasi,
      ),
    );
  }

  Widget _bangunKategori() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HeaderBagian(judul: 'Kategori'),
        const SizedBox(height: 12),
        Selector<PenyediaKatalog, String?>(
          selector: (_, k) => k.kategoriDipilih,
          builder: (context, kategoriDipilih, _) {
            return LayoutBuilder(
              builder: (context, constraints) {
                const double jarak = 10;
                const double lebarMinItem = 68;
                final int jumlah = _daftarKategori.length;
                final double lebarTotalMin =
                    jumlah * lebarMinItem + (jumlah - 1) * jarak;
                final bool pakaiBarisPenuh =
                    lebarTotalMin <= constraints.maxWidth;

                Widget bangunItem(int index, {double? lebar}) {
                  final item = _daftarKategori[index];
                  final bool terpilih = kategoriDipilih == item.nilai;

                  final konten = Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOut,
                        width: 68,
                        height: 68,
                        padding: item.gambarAsset != null
                            ? EdgeInsets.zero
                            : const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: terpilih
                              ? ZWarna.oranyeLembut
                              : ZWarna.permukaan,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: terpilih
                                ? ZWarna.oranye.withValues(alpha: 0.45)
                                : ZWarna.batas.withValues(alpha: 0.65),
                            width: terpilih ? 1.2 : 0.8,
                          ),
                          boxShadow: terpilih
                              ? null
                              : [
                                  BoxShadow(
                                    color: ZWarna.hitam.withValues(alpha: 0.03),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: item.gambarAsset != null
                            ? Image.asset(
                                item.gambarAsset!,
                                fit: BoxFit.contain,
                              )
                            : Icon(
                                item.ikon,
                                size: 28,
                                color: terpilih
                                    ? ZWarna.oranye
                                    : ZWarna.charcoal,
                              ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.2,
                          color: terpilih ? ZWarna.hitam : ZWarna.charcoal,
                          fontWeight:
                              terpilih ? FontWeight.w600 : FontWeight.w500,
                        ),
                      ),
                    ],
                  );

                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _pilihKategori(item.nilai),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: lebar != null
                            ? SizedBox(width: lebar, child: konten)
                            : konten,
                      ),
                    ),
                  );
                }

                if (pakaiBarisPenuh) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < jumlah; i++) ...[
                        if (i > 0) const SizedBox(width: jarak),
                        Expanded(child: bangunItem(i)),
                      ],
                    ],
                  );
                }

                return SizedBox(
                  height: 98,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: jumlah,
                    separatorBuilder: (_, __) => const SizedBox(width: jarak),
                    itemBuilder: (_, i) => bangunItem(i, lebar: 72),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _bangunBrandPilihan() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HeaderBagian(judul: 'Brand'),
        const SizedBox(height: 12),
        Selector<PenyediaKatalog, String>(
          selector: (_, k) => k.pencarian,
          builder: (context, pencarianAktif, _) {
            return LayoutBuilder(
              builder: (context, constraints) {
                final bool layarLebar = constraints.maxWidth >= 660;
                final double ukuranKartu = layarLebar ? 112.0 : 96.0;
                const double jarak = 10.0;

                Widget buatKartuBrand(int index) {
                  final brand = _daftarBrand[index];
                  final String namaBrand = brand['nama'] as String;
                  final bool terpilih = pencarianAktif.toLowerCase() ==
                      namaBrand.toLowerCase();

                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    width: ukuranKartu,
                    height: ukuranKartu,
                    decoration: BoxDecoration(
                      color: const Color(0xFF171717),
                      borderRadius: BorderRadius.circular(ZRadius.sedang + 2),
                      border: Border.all(
                        color: terpilih ? ZWarna.oranye : ZWarna.batas,
                        width: terpilih ? 1.8 : 1,
                      ),
                      boxShadow: ZBayangan.halus,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => _cariBrand(namaBrand),
                        child: Image.asset(
                          brand['gambar'] as String,
                          fit: BoxFit.cover,
                          alignment: Alignment.center,
                          errorBuilder: (context, error, stackTrace) => Center(
                            child: Text(
                              namaBrand,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: ZWarna.putih,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }

                final double lebarSemuaKartu =
                    _daftarBrand.length * ukuranKartu +
                        (_daftarBrand.length - 1) * jarak;

                if (lebarSemuaKartu <= constraints.maxWidth) {
                  return Row(
                    children: [
                      for (var index = 0;
                          index < _daftarBrand.length;
                          index++) ...[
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
            );
          },
        ),
      ],
    );
  }

  Widget _bangunKonten(PenyediaKatalog katalog) {
    final bool tampilkanBeranda =
        katalog.pencarian.isEmpty && katalog.kategoriDipilih == null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double lebarLayar = constraints.maxWidth;
        final double lebarKonten = lebarLayar > 1200 ? 1200 : lebarLayar;
        final double paddingSisi =
            lebarLayar > 1200 ? (lebarLayar - 1200) / 2 + 16 : 16;
        final int kolom = _jumlahKolom(lebarKonten);
        final double rasio = _rasioKartu(lebarKonten);

        return RefreshIndicator(
          onRefresh: () async {
            final penyediaKeranjang = context.read<PenyediaKeranjang>();
            await katalog.muatData(ulang: true);
            await penyediaKeranjang.muatDiam();
          },
          color: ZWarna.oranye,
          backgroundColor: ZWarna.permukaan,
          child: CustomScrollView(
            controller: _pengontrolGulir,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              if (tampilkanBeranda) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                        paddingSisi, 8, paddingSisi, 18),
                    child: HeroCarousel(
                      slides: _slidesHero,
                      saatCtaDitekan: _pilihKategori,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                        paddingSisi, 0, paddingSisi, 20),
                    child: _bangunKategori(),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                        paddingSisi, 0, paddingSisi, 22),
                    child: _bangunBrandPilihan(),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                        paddingSisi, 0, paddingSisi, 12),
                    child: const HeaderBagian(judul: 'Produk Pilihan'),
                  ),
                ),
              ] else ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                        paddingSisi, 8, paddingSisi, 14),
                    child: _bangunKategori(),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                        paddingSisi, 2, paddingSisi, 12),
                    child: HeaderBagian(
                      judul: katalog.pencarian.isNotEmpty
                          ? 'Hasil "${katalog.pencarian}"'
                          : 'Hasil Produk',
                      subjudul:
                          '${katalog.daftarProduk.length} produk ditampilkan',
                      teksAksi: 'Reset',
                      saatAksi: () {
                        _pengontrolCari.clear();
                        katalog.aturPencarian('');
                        katalog.aturKategori(null);
                        katalog.muatData(ulang: true);
                        setState(() {});
                      },
                    ),
                  ),
                ),
              ],
              if (katalog.keadaan == KeadaanMuat.memuat &&
                  katalog.daftarProduk.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                        paddingSisi, 0, paddingSisi, 24),
                    child: KerangkaProdukGrid(
                      jumlah: kolom * 2,
                      jumlahKolom: kolom,
                    ),
                  ),
                )
              else if (katalog.keadaan == KeadaanMuat.galat &&
                  katalog.daftarProduk.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                        paddingSisi, 8, paddingSisi, 24),
                    child: TampilanGalat(
                      galat: katalog.galat ??
                          ServerException('Terjadi kesalahan sistem'),
                      saatCobaLagi: () => katalog.muatData(ulang: true),
                    ),
                  ),
                )
              else if (katalog.daftarProduk.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                        paddingSisi, 8, paddingSisi, 24),
                    child: TampilanKosong(
                      ikon: Icons.devices_outlined,
                      judul: 'Tidak Ada Produk Ditemukan',
                      pesan:
                          'Coba ubah kata kunci pencarian atau pilih kategori lain.',
                      teksTombolAksi: 'Reset Filter',
                      saatTombolDitekan: () {
                        _pengontrolCari.clear();
                        katalog.aturPencarian('');
                        katalog.aturKategori(null);
                        katalog.muatData(ulang: true);
                        setState(() {});
                      },
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                      paddingSisi, 0, paddingSisi, 24),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: kolom,
                      childAspectRatio: rasio,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (ctx, i) {
                        if (i >= katalog.daftarProduk.length) {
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

                        final prod = katalog.daftarProduk[i];
                        return KartuProduk(
                          produk: prod,
                          saatDiketuk: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (c) => RincianProdukPage(
                                  idProduk: prod.id,
                                ),
                              ),
                            );
                          },
                        );
                      },
                      childCount: katalog.daftarProduk.length +
                          (katalog.apakahMemuatLagi ? 2 : 0),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
