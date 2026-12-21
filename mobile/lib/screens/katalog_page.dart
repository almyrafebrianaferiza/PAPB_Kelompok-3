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

  final List<String> _daftarKategori = [
    'Semua',
    'gadget',
    'laptop',
    'tv',
    'monitor',
    'tablet',
  ];

  static const Map<String, IconData> _ikonKategori = {
    'Semua': Icons.grid_view_rounded,
    'gadget': Icons.smartphone_rounded,
    'laptop': Icons.laptop_mac_rounded,
    'tv': Icons.tv_rounded,
    'monitor': Icons.monitor_rounded,
    'tablet': Icons.tablet_mac_rounded,
  };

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
      await _tampilkanLembarAkun();
    }

    if (mounted) {
      setState(() => _indeksNavigasi = 0);
    }
  }

  Future<void> _tampilkanLembarAkun() async {
    final auth = context.read<PenyediaAuth?>();
    final pelanggan = auth?.pelanggan;

    final inginKeluar = await showModalBottomSheet<bool>(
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
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: ZWarna.oranyeLembut,
                      borderRadius: BorderRadius.circular(ZRadius.besar),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.person_outline_rounded,
                      color: ZWarna.oranye,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pelanggan?.nama ?? 'Akun Pelanggan',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: ZWarna.hitam,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          pelanggan != null && pelanggan.email.isNotEmpty
                              ? pelanggan.email
                              : 'Informasi akun tidak tersedia',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: ZWarna.teksSamar,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (pelanggan?.noHp != null &&
                  pelanggan!.noHp!.trim().isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: ZWarna.latar,
                    borderRadius: BorderRadius.circular(ZRadius.sedang),
                    border: Border.all(color: ZWarna.batas),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.phone_outlined,
                        size: 17,
                        color: ZWarna.teksSamar,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          pelanggan.noHp!,
                          style: const TextStyle(
                            color: ZWarna.charcoal,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              const Divider(height: 1, color: ZWarna.batas),
              const SizedBox(height: 14),
              if (auth != null)
                OutlinedButton.icon(
                  onPressed: () => Navigator.pop(ctx, true),
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('Keluar dari Akun'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ZWarna.galat,
                    backgroundColor: ZWarna.permukaan,
                    side: const BorderSide(color: ZWarna.galat),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(ZRadius.sedang + 2),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              else
                ElevatedButton(
                  style: tombolUtama(),
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Tutup'),
                ),
            ],
          ),
        ),
      ),
    );

    if (inginKeluar == true && mounted) {
      await _konfirmasiKeluar();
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
        toolbarHeight: 62,
        title: const LogoZenvora(ukuran: 20, tampilkanSubjudul: true),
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
      body: Column(
        children: [
          Container(
            color: ZWarna.permukaan,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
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
                    fillColor: ZWarna.permukaanTinggi,
                    hintStyle: const TextStyle(
                      color: ZWarna.teksSamar,
                      fontSize: 13.5,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(ZRadius.sedang),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(ZRadius.sedang),
                      borderSide: BorderSide.none,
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
          Container(
            color: ZWarna.permukaan,
            height: 48,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Selector<PenyediaKatalog, String?>(
                  selector: (_, k) => k.kategoriDipilih,
                  builder: (context, kategoriDipilih, _) {
                    return ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      itemCount: _daftarKategori.length,
                      separatorBuilder: (ctx, i) => const SizedBox(width: 8),
                      itemBuilder: (ctx, i) {
                        final kat = _daftarKategori[i];
                        final bool terpilih =
                            (kategoriDipilih == null && kat == 'Semua') ||
                                kategoriDipilih == kat;
                        final label = kat == 'Semua'
                            ? kat
                            : '${kat[0].toUpperCase()}${kat.substring(1)}';

                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOut,
                          decoration: BoxDecoration(
                            color: terpilih
                                ? ZWarna.hitam
                                : ZWarna.permukaanTinggi,
                            borderRadius: BorderRadius.circular(ZRadius.penuh),
                            border: Border.all(
                              color: terpilih ? ZWarna.hitam : ZWarna.batas,
                            ),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius:
                                  BorderRadius.circular(ZRadius.penuh),
                              onTap: () =>
                                  _pilihKategori(kat == 'Semua' ? null : kat),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 6),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _ikonKategori[kat] ??
                                          Icons.devices_outlined,
                                      size: 14,
                                      color: terpilih
                                          ? ZWarna.oranyeTerang
                                          : ZWarna.teksSamar,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      label,
                                      style: TextStyle(
                                        color: terpilih
                                            ? ZWarna.putih
                                            : ZWarna.charcoal,
                                        fontSize: 12.5,
                                        fontWeight: terpilih
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ),
          const Divider(height: 1, thickness: 1, color: ZWarna.batas),
          Expanded(
            child: Consumer<PenyediaKatalog>(
              builder: (context, katalog, _) => _bangunKonten(katalog),
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigasiBawahZenvora(
        indeksAktif: _indeksNavigasi,
        saatDipilih: _tanganiPilihNavigasi,
      ),
    );
  }

  Widget _bangunKeunggulanLayanan() {
    const keunggulan = [
      (
        ikon: Icons.verified_outlined,
        judul: 'Garansi Original',
        keterangan: '100% produk resmi & bergaransi',
      ),
      (
        ikon: Icons.local_shipping_outlined,
        judul: 'Pengiriman Cepat',
        keterangan: 'Ekspedisi aman & terpercaya',
      ),
      (
        ikon: Icons.shield_outlined,
        judul: 'Pembayaran Aman',
        keterangan: 'Terverifikasi otomatis & praktis',
      ),
    ];

    Widget buatKartu(int index, {required double lebar}) {
      return Container(
        width: lebar,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: ZWarna.permukaan,
          borderRadius: BorderRadius.circular(ZRadius.besar),
          border: Border.all(color: ZWarna.batas),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: ZWarna.oranyeLembut,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                keunggulan[index].ikon,
                color: ZWarna.oranye,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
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
                      color: ZWarna.hitam,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    keunggulan[index].keterangan,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: ZWarna.teksSamar,
                      fontSize: 11,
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
            height: 68,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: keunggulan.length,
              separatorBuilder: (context, index) => const SizedBox(width: 10),
              itemBuilder: (context, index) => buatKartu(index, lebar: 248),
            ),
          );
        }

        return Row(
          children: [
            for (var index = 0; index < keunggulan.length; index++) ...[
              if (index > 0) const SizedBox(width: 12),
              Expanded(child: buatKartu(index, lebar: double.infinity)),
            ],
          ],
        );
      },
    );
  }

  Widget _bangunBrandPilihan() {
    const ukuranKartu = 124.0;

    Widget buatKartuBrand(int index) {
      final brand = _daftarBrand[index];
      return Container(
        width: ukuranKartu,
        height: ukuranKartu,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(ZRadius.besar),
          boxShadow: ZBayangan.halus,
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: ZWarna.hitam,
          child: InkWell(
            onTap: () => _cariBrand(brand['nama'] as String),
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
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.65),
                      ],
                      stops: const [0.45, 1.0],
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomLeft,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                    child: Text(
                      brand['nama'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: ZWarna.putih,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HeaderBagian(
          judul: 'Jelajahi Brand',
          subjudul: 'Temukan perangkat dari merek favoritmu',
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            const jarak = 12.0;
            final lebarSemuaKartu = _daftarBrand.length * ukuranKartu +
                (_daftarBrand.length - 1) * jarak;

            if (lebarSemuaKartu <= constraints.maxWidth) {
              return Row(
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
                        paddingSisi, 16, paddingSisi, 14),
                    child: HeroCarousel(
                      slides: _slidesHero,
                      saatCtaDitekan: _pilihKategori,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: paddingSisi),
                    child: _bangunKeunggulanLayanan(),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                        paddingSisi, 24, paddingSisi, 6),
                    child: _bangunBrandPilihan(),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                        paddingSisi, 22, paddingSisi, 12),
                    child: const HeaderBagian(
                      judul: 'Produk Pilihan',
                      subjudul: 'Pilihan perangkat untuk kebutuhan digitalmu',
                    ),
                  ),
                ),
              ] else
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                        paddingSisi, 18, paddingSisi, 12),
                    child: HeaderBagian(
                      judul: katalog.pencarian.isNotEmpty
                          ? 'Hasil "${katalog.pencarian}"'
                          : 'Hasil Produk',
                      subjudul: '${katalog.daftarProduk.length} produk ditampilkan',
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
