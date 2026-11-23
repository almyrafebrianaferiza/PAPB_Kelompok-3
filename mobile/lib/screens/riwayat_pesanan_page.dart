import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../enums/keadaan_muat.dart';
import '../exceptions/galat_api.dart';
import '../providers/penyedia_pesanan.dart';
import '../widgets/tampilan_galat.dart';
import '../widgets/tampilan_kosong.dart';
import '../theme/zenvora_warna.dart';
import 'rincian_pesanan_page.dart';

class RiwayatPesananPage extends StatefulWidget {
  const RiwayatPesananPage({super.key});

  @override
  State<RiwayatPesananPage> createState() => _RiwayatPesananPageState();
}

class _RiwayatPesananPageState extends State<RiwayatPesananPage> {
  @override
  void initState() {
    super.initState();
    context.read<PenyediaPesanan>().muat();
  }

  String _formatRupiah(num nominal) {
    final format = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);
    return format.format(nominal);
  }

  String _labelStatus(String status) {
    switch (status) {
      case 'menunggu_pembayaran':
        return 'Menunggu Pembayaran';
      case 'menunggu_konfirmasi':
        return 'Menunggu Konfirmasi';
      case 'dibayar':
        return 'Dibayar';
      case 'diproses':
        return 'Diproses';
      case 'dikirim':
        return 'Dikirim';
      case 'selesai':
        return 'Selesai';
      case 'dibatalkan':
        return 'Dibatalkan';
      default:
        return status;
    }
  }

  Color _warnaStatus(String status) {
    switch (status) {
      case 'menunggu_pembayaran':
        return ZWarna.peringatan;
      case 'menunggu_konfirmasi':
        return ZWarna.peringatan;
      case 'dibayar':
        return ZWarna.info;
      case 'diproses':
        return ZWarna.info;
      case 'dikirim':
        return ZWarna.info;
      case 'selesai':
        return ZWarna.sukses;
      case 'dibatalkan':
        return ZWarna.galat;
      default:
        return ZWarna.teksSekunder;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ZWarna.hitam,
      appBar: AppBar(
        title: const Text('Riwayat Pesanan'),
      ),
      body: _bangunBadan(),
    );
  }

  Widget _bangunBadan() {
    final penyedia = context.watch<PenyediaPesanan>();

    if (penyedia.keadaan == KeadaanMuat.memuat) {
      return const Center(child: CircularProgressIndicator(color: ZWarna.oranye));
    }

    if (penyedia.keadaan == KeadaanMuat.galat) {
      return TampilanGalat(
        galat: penyedia.galat ?? ServerException('Gagal memuat riwayat pesanan'),
        saatCobaLagi: () => penyedia.muat(),
      );
    }

    if (penyedia.daftar.isEmpty) {
      return TampilanKosong(
        ikon: Icons.receipt_long_outlined,
        judul: 'Belum Ada Pesanan',
        pesan: 'Anda belum pernah melakukan pemesanan perangkat elektronik di Zenvorā.',
        teksTombolAksi: 'Jelajahi Produk',
        saatTombolDitekan: () => Navigator.pop(context),
      );
    }

    return RefreshIndicator(
      onRefresh: () => penyedia.muat(),
      color: ZWarna.oranye,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: penyedia.daftar.length,
        separatorBuilder: (ctx, i) => const SizedBox(height: 12),
        itemBuilder: (ctx, i) {
          final p = penyedia.daftar[i];
          final warna = _warnaStatus(p.status);

          return Card(
            elevation: 1,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (c) => RincianPesananPage(
                      idPesanan: p.id,
                    ),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          p.nomorPesanan,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: warna.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            _labelStatus(p.status),
                            style: TextStyle(
                              color: warna,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      p.dibuatPada,
                      style: const TextStyle(fontSize: 11, color: ZWarna.teksSekunder),
                    ),
                    const Divider(height: 16, color: ZWarna.batas),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${p.jumlahBarang} item',
                          style: const TextStyle(fontSize: 12, color: ZWarna.teksSamar),
                        ),
                        Text(
                          _formatRupiah(p.total),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: ZWarna.putih,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
