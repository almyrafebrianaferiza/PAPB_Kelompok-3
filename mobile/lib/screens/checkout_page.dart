import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../enums/keadaan_muat.dart';
import '../exceptions/galat_api.dart';
import '../models/keranjang.dart';
import '../models/kota_tujuan.dart';
import '../models/kurir.dart';
import '../models/metode_pembayaran.dart';
import '../providers/penyedia_antrean.dart';
import '../providers/penyedia_checkout.dart';
import '../providers/penyedia_keranjang.dart';
import '../theme/zenvora_warna.dart';
import '../widgets/gambar_produk.dart';
import '../widgets/tampilan_galat.dart';
import 'pilih_lokasi_page.dart';
import 'rincian_pesanan_page.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _kunciForm = GlobalKey<FormState>();

  KeadaanMuat _keadaan = KeadaanMuat.memuat;
  GalatApi? _galat;

  KotaTujuan? _kotaTerpilih;
  Kurir? _kurirTerpilih;
  MetodePembayaran? _metodeTerpilih;

  final TextEditingController _pengontrolNama =
      TextEditingController(text: 'Ahmad Fauzi');
  final TextEditingController _pengontrolAlamat =
      TextEditingController(text: 'Jl. Ijen No. 45, Klojen, Kota Malang');

  bool _sedangCheckout = false;
  bool _sedangDeteksiLokasi = false;
  // Titik rumah dari peta/GPS (opsional); dipakai untuk lacak kurir.
  LatLng? _titikLokasi;
  Map<String, String> _galatServer = {};

  Future<void> _bukaPilihLokasi() async {
    final penyediaCheckout = context.read<PenyediaCheckout>();
    final hasil = await Navigator.push<LokasiTerpilih>(
      context,
      MaterialPageRoute(
        builder: (_) => PilihLokasiPage(
          titikAwal: _titikLokasi,
          geocodingBalik: penyediaCheckout.api.geocodingBalik,
        ),
      ),
    );
    if (hasil == null || !mounted) return;

    final kotaCocok = hasil.alamat.isEmpty
        ? null
        : cocokkanKota(hasil.alamat, penyediaCheckout.daftarKota);
    setState(() {
      _titikLokasi = hasil.titik;
      // Alamat dari peta hanya mengisi kolom; pembeli tetap bisa mengubahnya.
      if (hasil.alamat.isNotEmpty) _pengontrolAlamat.text = hasil.alamat;
      _hapusGalatServer();
    });
    if (kotaCocok != null) _pilihKota(kotaCocok);
  }

  Widget _tombolPeta() {
    final titik = _titikLokasi;
    final galatTitik =
        _galatServer['lat_penerima'] ?? _galatServer['lng_penerima'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            key: const Key('tombol-pilih-lokasi-peta'),
            onPressed: _sedangCheckout ? null : _bukaPilihLokasi,
            icon: const Icon(Icons.map_outlined, size: 18),
            label: Text(titik == null
                ? 'Pilih Lokasi di Peta'
                : 'Ubah Titik Lokasi di Peta'),
            style: tombolSekunder(),
          ),
        ),
        if (titik != null) ...[
          const SizedBox(height: 8),
          Container(
            key: const Key('info-titik-lokasi'),
            padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
            decoration: BoxDecoration(
              color: ZWarna.oranyeLembut,
              borderRadius: BorderRadius.circular(ZRadius.sedang),
            ),
            child: Row(
              children: [
                const Icon(Icons.push_pin_rounded,
                    size: 16, color: ZWarna.oranye),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Titik peta tersimpan '
                    '(${titik.latitude.toStringAsFixed(5)}, '
                    '${titik.longitude.toStringAsFixed(5)})',
                    style: const TextStyle(
                        fontSize: 12, color: ZWarna.charcoal),
                  ),
                ),
                IconButton(
                  key: const Key('tombol-hapus-titik'),
                  tooltip: 'Hapus titik peta',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close_rounded,
                      size: 18, color: ZWarna.teksSekunder),
                  onPressed: () => setState(() => _titikLokasi = null),
                ),
              ],
            ),
          ),
        ] else
          const Padding(
            padding: EdgeInsets.only(top: 6, left: 2),
            child: Text(
              'Opsional: titik peta membuat kurir bisa dilacak di peta.',
              style: TextStyle(fontSize: 11.5, color: ZWarna.teksSamar),
            ),
          ),
        if (galatTitik != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 2),
            child: Text(galatTitik,
                style: const TextStyle(fontSize: 12, color: ZWarna.galat)),
          ),
      ],
    );
  }

  Future<void> _deteksiLokasiOtomatis() async {
    final penyediaCheckout = context.read<PenyediaCheckout>();
    setState(() => _sedangDeteksiLokasi = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Layanan lokasi (GPS) tidak aktif. Silakan aktifkan GPS perangkat.'),
              backgroundColor: ZWarna.peringatan,
            ),
          );
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Izin akses lokasi ditolak.'),
                backgroundColor: ZWarna.galat,
              ),
            );
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Izin lokasi ditolak permanen. Buka pengaturan untuk mengizinkan.'),
              backgroundColor: ZWarna.galat,
            ),
          );
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );

      final alamatDitemukan = await penyediaCheckout.api.geocodingBalik(
        position.latitude,
        position.longitude,
      );

      if (mounted) {
        final kotaCocok =
            cocokkanKota(alamatDitemukan, penyediaCheckout.daftarKota);

        setState(() {
          _pengontrolAlamat.text = alamatDitemukan;
          _titikLokasi = LatLng(position.latitude, position.longitude);
          _hapusGalatServer();
        });

        if (kotaCocok != null) {
          _pilihKota(kotaCocok);
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(kotaCocok != null
                ? 'Lokasi terdeteksi: ${kotaCocok.nama} (${kotaCocok.namaZona}).'
                : 'Alamat terisi, tetapi kotanya tidak ada di daftar. Pilih kota tujuan secara manual.'),
            backgroundColor:
                kotaCocok != null ? ZWarna.sukses : ZWarna.peringatan,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Gagal mendeteksi lokasi otomatis. Silakan masukkan alamat manual.'),
            backgroundColor: ZWarna.galat,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sedangDeteksiLokasi = false);
      }
    }
  }

  Future<void> _pilihKota(KotaTujuan kota) async {
    setState(() {
      _kotaTerpilih = kota;
      _kurirTerpilih = null;
      _hapusGalatServer();
    });
    final kurir = await context.read<PenyediaCheckout>().muatKurirKota(kota);
    // Abaikan jawaban untuk kota yang sudah diganti.
    if (!mounted || _kotaTerpilih != kota) return;
    setState(() {
      _kurirTerpilih = kurir.where((k) => k.bisaDipakai).firstOrNull;
    });
  }

  Future<void> _bukaPemilihKota() async {
    final daftarKota = context.read<PenyediaCheckout>().daftarKota;
    final kota = await showModalBottomSheet<KotaTujuan>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ZWarna.permukaan,
      builder: (_) => _PemilihKota(daftarKota: daftarKota),
    );
    if (kota != null && kota != _kotaTerpilih) _pilihKota(kota);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _muatDataPersiapan();
    });
  }

  @override
  void dispose() {
    _pengontrolNama.dispose();
    _pengontrolAlamat.dispose();
    super.dispose();
  }

  void _hapusGalatServer() {
    if (_galatServer.isNotEmpty) {
      setState(() => _galatServer = {});
    }
  }

  Future<void> _muatDataPersiapan() async {
    setState(() {
      _keadaan = KeadaanMuat.memuat;
      _galat = null;
    });

    try {
      final penyediaKeranjang = context.read<PenyediaKeranjang>();
      final penyediaCheckout = context.read<PenyediaCheckout>();

      await Future.wait([
        penyediaKeranjang.muat(),
        penyediaCheckout.muatOpsi(),
      ]);

      if (mounted) {
        final metode = penyediaCheckout.daftarMetode;
        setState(() {
          _kurirTerpilih = null;
          if (metode.isNotEmpty) _metodeTerpilih = metode.first;
          _keadaan = KeadaanMuat.berhasil;
        });
        // Coba ulang setelah galat: kurir untuk kota yang sudah dipilih dimuat lagi.
        final kota = _kotaTerpilih;
        if (kota != null) _pilihKota(kota);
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

  int get _ongkirEstimasi => _kurirTerpilih?.ongkir ?? 0;
  int get _totalEstimasi {
    final keranjang = context.read<PenyediaKeranjang>().keranjang;
    return _kurirTerpilih?.totalEstimasi ?? (keranjang?.subtotal ?? 0);
  }

  Future<void> _lakukanCheckout() async {
    if (_galatServer.isNotEmpty) {
      setState(() => _galatServer = {});
    }
    if (!_kunciForm.currentState!.validate()) return;
    final pesanKurang = _kotaTerpilih == null
        ? 'Pilih kota tujuan terlebih dahulu.'
        : _kurirTerpilih == null
            ? 'Belum ada kurir yang bisa dipakai untuk kiriman ini.'
            : _metodeTerpilih == null
                ? 'Pilih metode pembayaran terlebih dahulu.'
                : null;
    if (pesanKurang != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pesanKurang), backgroundColor: ZWarna.galat),
      );
      return;
    }

    setState(() => _sedangCheckout = true);

    try {
      final respon = await context.read<PenyediaAntrean>().checkout(
            kotaId: _kotaTerpilih!.id,
            kurirId: _kurirTerpilih!.id,
            metodePembayaranId: _metodeTerpilih!.id,
            namaPenerima: _pengontrolNama.text.trim(),
            alamatPenerima: _pengontrolAlamat.text.trim(),
            latPenerima: _titikLokasi?.latitude,
            lngPenerima: _titikLokasi?.longitude,
          );

      if (mounted && respon == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Koneksi bermasalah. Pesanan disimpan dan dikirim otomatis, jangan memesan ulang.'),
            backgroundColor: ZWarna.peringatan,
          ),
        );
        Navigator.pop(context);
      } else if (mounted && respon != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Pesanan berhasil dibuat: ${respon.nomorPesanan}'),
            backgroundColor: ZWarna.sukses,
          ),
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (ctx) => RincianPesananPage(
              idPesanan: respon.id,
              bayarLangsung: true,
            ),
          ),
        );
      }
    } on ValidasiException catch (e) {
      if (mounted) {
        setState(() {
          _galatServer = e.errors.map((k, v) => MapEntry(k, v.join(', ')));
        });
        final kolomLain = e.errors.keys.where((k) =>
            k != 'nama_penerima' && k != 'alamat_penerima' && k != 'kota_id');
        if (kolomLain.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(e.pesan),
              backgroundColor: ZWarna.galat,
            ),
          );
        }
      }
    } on GalatApi catch (e) {
      if (mounted) {
        if (e is BentrokException) {
          final soalBerat =
              e.data is Map && (e.data as Map).containsKey('max_berat_gram');
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Row(
                children: [
                  Icon(
                    soalBerat
                        ? Icons.scale_outlined
                        : Icons.inventory_2_outlined,
                    color: ZWarna.galat,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(soalBerat
                        ? 'Melebihi Batas Berat'
                        : 'Stok Tidak Mencukupi'),
                  ),
                ],
              ),
              content: Text(e.pesan),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Tutup'),
                ),
              ],
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.pesan), backgroundColor: ZWarna.galat),
          );
        }
      }
    } finally {
      if (mounted) {
        setState(() {
          _sedangCheckout = false;
        });
      }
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
      appBar: AppBar(title: const Text('Pengiriman & Checkout')),
      body: _bangunBadan(),
      bottomNavigationBar: _bangunBarBawah(),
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
        galat: _galat ?? ServerException('Gagal memuat opsi checkout'),
        saatCobaLagi: _muatDataPersiapan,
      );
    }

    return Form(
      key: _kunciForm,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _kartuBagian(
                  judul: '1. Informasi Penerima',
                  ikon: Icons.location_on_outlined,
                  anak: Column(
                    children: [
                      TextFormField(
                        controller: _pengontrolNama,
                        onChanged: (_) => _hapusGalatServer(),
                        style:
                            const TextStyle(color: ZWarna.hitam, fontSize: 14),
                        decoration: dekorasiInput(
                          label: 'Nama Lengkap Penerima *',
                          awalan: const Icon(Icons.person_outline, size: 20),
                          pesanGalat: _galatServer['nama_penerima'],
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _pengontrolAlamat,
                        onChanged: (_) => _hapusGalatServer(),
                        maxLines: 2,
                        style:
                            const TextStyle(color: ZWarna.hitam, fontSize: 14),
                        decoration: dekorasiInput(
                          label: 'Alamat Lengkap Pengiriman *',
                          petunjuk:
                              'Jalan, nomor rumah, RT/RW, kecamatan, kota',
                          awalan:
                              const Icon(Icons.location_on_outlined, size: 20),
                          akhiran: _sedangDeteksiLokasi
                              ? const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  ),
                                )
                              : IconButton(
                                  icon: const Icon(Icons.my_location_rounded,
                                      color: ZWarna.oranye, size: 20),
                                  tooltip: 'Gunakan Lokasi Saat Ini (GPS)',
                                  onPressed: _deteksiLokasiOtomatis,
                                ),
                          pesanGalat: _galatServer['alamat_penerima'],
                        ),
                      ),
                      const SizedBox(height: 10),
                      _tombolPeta(),
                      const SizedBox(height: 14),
                      InkWell(
                        borderRadius: BorderRadius.circular(ZRadius.sedang),
                        onTap: _bukaPemilihKota,
                        child: InputDecorator(
                          isEmpty: _kotaTerpilih == null,
                          decoration: dekorasiInput(
                            label: 'Kota / Kabupaten Tujuan *',
                            petunjuk: 'Ketuk untuk memilih kota tujuan',
                            awalan: const Icon(Icons.location_city_outlined,
                                size: 20),
                            akhiran: const Icon(Icons.search, size: 20),
                            pesanGalat: _galatServer['kota_id'],
                          ),
                          child: _kotaTerpilih == null
                              ? null
                              : Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        _kotaTerpilih!.label,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontSize: 14,
                                            color: ZWarna.hitam),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    _LabelZona(kota: _kotaTerpilih!),
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _kartuBagian(
                  judul: '2. Ekspedisi & Jasa Kirim Elektronik',
                  ikon: Icons.local_shipping_outlined,
                  anak: Consumer<PenyediaCheckout>(
                    builder: (context, checkout, _) {
                      if (_kotaTerpilih == null) {
                        return const _PesanKurir(
                          ikon: Icons.local_shipping_outlined,
                          pesan:
                              'Pilih kota tujuan dulu. Kurir dan ongkir menyesuaikan jarak dari toko di Malang.',
                        );
                      }
                      if (checkout.sedangMuatKurir) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final daftarKurir = checkout.daftarKurir;
                      if (daftarKurir.isEmpty) {
                        return const _PesanKurir(
                          ikon: Icons.cloud_off_outlined,
                          pesan:
                              'Kurir untuk kota ini belum bisa dimuat. Periksa koneksi lalu pilih kota lagi.',
                        );
                      }
                      final adaYangBisa = daftarKurir.any((k) => k.bisaDipakai);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RadioGroup<Kurir>(
                            groupValue: _kurirTerpilih,
                            onChanged: (val) {
                              _hapusGalatServer();
                              setState(() => _kurirTerpilih = val);
                            },
                            child: Column(
                              children: [
                                for (var i = 0;
                                    i < daftarKurir.length;
                                    i++) ...[
                                  if (i > 0) const SizedBox(height: 8),
                                  _kartuKurir(daftarKurir[i]),
                                ],
                              ],
                            ),
                          ),
                          if (!adaYangBisa)
                            const _PesanKurir(
                              ikon: Icons.scale_outlined,
                              warna: ZWarna.galat,
                              pesan:
                                  'Kiriman terlalu berat untuk tujuan ini. Kurangi jumlah barang di keranjang.',
                            ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                _kartuBagian(
                  judul: '3. Metode Pembayaran',
                  ikon: Icons.account_balance_wallet_outlined,
                  anak: Selector<PenyediaCheckout, List<MetodePembayaran>>(
                    selector: (_, c) => c.daftarMetode,
                    builder: (context, daftarMetode, _) {
                      return RadioGroup<MetodePembayaran>(
                        groupValue: _metodeTerpilih,
                        onChanged: (val) {
                          _hapusGalatServer();
                          setState(() => _metodeTerpilih = val);
                        },
                        child: Column(
                          children: [
                            for (var i = 0; i < daftarMetode.length; i++) ...[
                              if (i > 0) const SizedBox(height: 8),
                              Container(
                                decoration: BoxDecoration(
                                  color: _metodeTerpilih == daftarMetode[i]
                                      ? ZWarna.oranyeLembut
                                          .withValues(alpha: 0.6)
                                      : ZWarna.permukaan,
                                  borderRadius:
                                      BorderRadius.circular(ZRadius.sedang),
                                  border: Border.all(
                                    color: _metodeTerpilih == daftarMetode[i]
                                        ? ZWarna.oranye
                                        : ZWarna.batas,
                                    width: _metodeTerpilih == daftarMetode[i]
                                        ? 1.4
                                        : 1,
                                  ),
                                ),
                                child: RadioListTile<MetodePembayaran>(
                                  value: daftarMetode[i],
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 2),
                                  activeColor: ZWarna.oranye,
                                  title: Text(
                                    daftarMetode[i].nama,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13.5,
                                      color: ZWarna.hitam,
                                    ),
                                  ),
                                  subtitle: Text(
                                    daftarMetode[i].kode,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: ZWarna.teksSamar,
                                    ),
                                  ),
                                  secondary: Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: ZWarna.oranyeLembut,
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: Icon(
                                      daftarMetode[i]
                                              .kode
                                              .toLowerCase()
                                              .contains('qris')
                                          ? Icons.qr_code_2_rounded
                                          : Icons.account_balance_rounded,
                                      color: ZWarna.oranye,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                _kartuBagian(
                  judul: '4. Ringkasan Transaksi',
                  ikon: Icons.receipt_long_outlined,
                  anak: Selector<PenyediaKeranjang, Keranjang?>(
                    selector: (_, k) => k.keranjang,
                    builder: (context, keranjang, _) {
                      return Column(
                        children: [
                          if (keranjang != null)
                            for (final item in keranjang.item)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(
                                          ZRadius.kecil),
                                      child: SizedBox(
                                        width: 48,
                                        height: 48,
                                        child: GambarProduk(
                                          gambarUrl: item.gambarUrl,
                                          ukuranIkon: 22,
                                          warnaLatar: ZWarna.permukaanTinggi,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        '${item.nama} • ${item.jumlah} item',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: ZWarna.charcoal,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          const Divider(height: 18, color: ZWarna.batas),
                          _barisRincian(
                            'Total Produk (${keranjang?.totalJumlah ?? 0} item)',
                            _formatRupiah(keranjang?.subtotal ?? 0),
                          ),
                          const SizedBox(height: 8),
                          _barisRincian(
                            'Ongkos Kirim (${_kurirTerpilih?.nama ?? "-"})',
                            _formatRupiah(_ongkirEstimasi),
                          ),
                          const Divider(height: 20, color: ZWarna.batas),
                          _barisRincian(
                            'Total Pembayaran',
                            _formatRupiah(_totalEstimasi),
                            tebal: true,
                            warna: ZWarna.oranye,
                            ukuran: 16,
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Kartu satu kurir. Kurir yang melebihi batas berat tampil nonaktif
  // beserta alasannya dari server.
  Widget _kartuKurir(Kurir k) {
    final terpilih = _kurirTerpilih == k;
    return Container(
      decoration: BoxDecoration(
        color: terpilih
            ? ZWarna.oranyeLembut.withValues(alpha: 0.6)
            : k.bisaDipakai
                ? ZWarna.permukaan
                : ZWarna.permukaanTinggi,
        borderRadius: BorderRadius.circular(ZRadius.sedang),
        border: Border.all(
          color: terpilih ? ZWarna.oranye : ZWarna.batas,
          width: terpilih ? 1.4 : 1,
        ),
      ),
      child: RadioListTile<Kurir>(
        value: k,
        enabled: k.bisaDipakai,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        activeColor: ZWarna.oranye,
        title: Text(
          k.nama,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
            color: k.bisaDipakai ? ZWarna.hitam : ZWarna.teksNonaktif,
          ),
        ),
        subtitle: Text(
          k.bisaDipakai
              ? '${k.wilayah} • ${_formatRupiah(k.tarifPerKg)}/kg (berat ${k.beratKgTertagih} kg)'
              : k.alasan ?? 'Tidak bisa dipakai',
          style: TextStyle(
            fontSize: 11.5,
            color: k.bisaDipakai ? ZWarna.teksSamar : ZWarna.galat,
          ),
        ),
        secondary: Text(
          _formatRupiah(k.ongkir),
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
            color: k.bisaDipakai ? ZWarna.oranye : ZWarna.teksNonaktif,
          ),
        ),
      ),
    );
  }

  Widget _kartuBagian({
    required String judul,
    required IconData ikon,
    required Widget anak,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: ZWarna.permukaan,
        borderRadius: BorderRadius.circular(ZRadius.besar),
        border: Border.all(color: ZWarna.batas),
        boxShadow: ZBayangan.halus,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: ZWarna.oranyeLembut,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(ikon, size: 17, color: ZWarna.oranye),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  judul,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: ZWarna.hitam,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          anak,
        ],
      ),
    );
  }

  Widget _barisRincian(
    String label,
    String nilai, {
    bool tebal = false,
    Color? warna,
    double ukuran = 13.5,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              fontSize: ukuran,
              color: tebal ? ZWarna.hitam : ZWarna.teksSekunder,
              fontWeight: tebal ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          nilai,
          style: TextStyle(
            fontSize: ukuran,
            fontWeight: tebal ? FontWeight.w700 : FontWeight.w600,
            color: warna ?? ZWarna.hitam,
          ),
        ),
      ],
    );
  }

  Widget? _bangunBarBawah() {
    if (_keadaan != KeadaanMuat.berhasil) return null;
    final menunggu = context.watch<PenyediaAntrean>().adaCheckout;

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
                      'Total Tagihan',
                      style: TextStyle(fontSize: 11.5, color: ZWarna.teksSamar),
                    ),
                    Text(
                      _formatRupiah(_totalEstimasi),
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: ZWarna.hitam,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
                ElevatedButton(
                  style: tombolUtama(penuh: false),
                  onPressed:
                      _sedangCheckout || menunggu ? null : _lakukanCheckout,
                  child: _sedangCheckout
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: ZWarna.putih, strokeWidth: 2),
                        )
                      : Text(menunggu ? 'Menunggu Koneksi' : 'Buat Pesanan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Mencocokkan alamat hasil GPS dengan daftar kota. Nama lengkap
// ("Kabupaten Malang") didahulukan daripada nama inti ("Malang") agar
// kabupaten dan kota bernama sama tidak tertukar.
KotaTujuan? cocokkanKota(String alamat, List<KotaTujuan> daftarKota) {
  final teks = alamat.toLowerCase();
  bool memuat(String nama) => RegExp(
        r'(^|[^a-z])' + RegExp.escape(nama.toLowerCase()) + r'($|[^a-z])',
      ).hasMatch(teks);

  for (final kota in daftarKota) {
    if (memuat(kota.nama)) return kota;
  }
  for (final kota in daftarKota) {
    if (memuat(kota.namaInti)) return kota;
  }
  return null;
}

class _LabelZona extends StatelessWidget {
  final KotaTujuan kota;

  const _LabelZona({required this.kota});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: ZWarna.oranye.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(ZRadius.kecil),
      ),
      child: Text(
        kota.namaZona,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: ZWarna.oranye,
        ),
      ),
    );
  }
}

class _PesanKurir extends StatelessWidget {
  final IconData ikon;
  final String pesan;
  final Color warna;

  const _PesanKurir({
    required this.ikon,
    required this.pesan,
    this.warna = ZWarna.teksSekunder,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 20, color: warna),
          const SizedBox(width: 10),
          Expanded(
            child: Text(pesan, style: TextStyle(fontSize: 13, color: warna)),
          ),
        ],
      ),
    );
  }
}

// Lembar bawah berisi daftar kota yang bisa dicari berdasarkan nama atau provinsi.
class _PemilihKota extends StatefulWidget {
  final List<KotaTujuan> daftarKota;

  const _PemilihKota({required this.daftarKota});

  @override
  State<_PemilihKota> createState() => _PemilihKotaState();
}

class _PemilihKotaState extends State<_PemilihKota> {
  String _kataKunci = '';

  @override
  Widget build(BuildContext context) {
    final kunci = _kataKunci.trim().toLowerCase();
    final hasil = kunci.isEmpty
        ? widget.daftarKota
        : widget.daftarKota
            .where((k) => k.label.toLowerCase().contains(kunci))
            .toList();

    return SafeArea(
      child: Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.75,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: TextField(
                  autofocus: true,
                  onChanged: (v) => setState(() => _kataKunci = v),
                  decoration: const InputDecoration(
                    labelText: 'Cari kota atau provinsi',
                    prefixIcon: Icon(Icons.search, size: 20),
                  ),
                ),
              ),
              Expanded(
                child: widget.daftarKota.isEmpty
                    ? const Center(
                        child: Text(
                          'Daftar kota belum bisa dimuat. Periksa koneksi.',
                          style: TextStyle(color: ZWarna.teksSekunder),
                        ),
                      )
                    : hasil.isEmpty
                        ? const Center(
                            child: Text(
                              'Kota tidak ditemukan.',
                              style: TextStyle(color: ZWarna.teksSekunder),
                            ),
                          )
                        : ListView.builder(
                            itemCount: hasil.length,
                            itemBuilder: (context, i) {
                              final kota = hasil[i];
                              return ListTile(
                                title: Text(kota.nama,
                                    style:
                                        const TextStyle(color: ZWarna.hitam)),
                                subtitle: Text(kota.provinsi,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: ZWarna.teksSekunder)),
                                trailing: _LabelZona(kota: kota),
                                onTap: () => Navigator.pop(context, kota),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
