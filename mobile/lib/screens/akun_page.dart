import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/pelanggan.dart';
import '../providers/penyedia_auth.dart';
import '../theme/zenvora_warna.dart';
import 'keranjang_page.dart';
import 'riwayat_pesanan_page.dart';
import 'ubah_profil_page.dart';

// Halaman akun pembeli (menu "Akun" di navigasi bawah): profil, pintasan
// belanja, dan keluar. Menggantikan lembar akun yang dulu berupa pop up.
class AkunPage extends StatelessWidget {
  const AkunPage({super.key});

  Future<void> _bukaUbahProfil(BuildContext context) async {
    final auth = context.read<PenyediaAuth>();
    // Pesan sisa layar masuk tidak boleh ikut tampil di formulir profil
    auth.hapusPesan();
    final tersimpan = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const UbahProfilPage()),
    );
    if (tersimpan == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil berhasil diperbarui'),
          backgroundColor: ZWarna.sukses,
        ),
      );
    }
  }

  Future<void> _konfirmasiKeluar(BuildContext context) async {
    final auth = context.read<PenyediaAuth>();
    final navigator = Navigator.of(context);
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
            key: const Key('tombol-keluar-akun-ya'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar',
                style: TextStyle(
                    color: ZWarna.galat, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (yakin != true) return;
    await auth.keluar();
    // Tutup halaman ini; penjaga sesi di main.dart sudah menampilkan layar masuk
    navigator.popUntil((rute) => rute.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final pelanggan =
        context.select<PenyediaAuth?, Pelanggan?>((auth) => auth?.pelanggan);

    return Scaffold(
      key: const Key('halaman-akun'),
      appBar: AppBar(title: const Text('Akun Saya')),
      body: pelanggan == null
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Informasi akun tidak tersedia.',
                  style: TextStyle(color: ZWarna.teksSamar),
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                _KartuProfil(pelanggan: pelanggan),
                const SizedBox(height: 16),
                _Kartu(
                  judul: 'Informasi Akun',
                  aksi: TextButton.icon(
                    key: const Key('tombol-ubah-profil'),
                    onPressed: () => _bukaUbahProfil(context),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Ubah'),
                  ),
                  anak: Column(
                    children: [
                      _BarisInfo(
                        ikon: Icons.person_outline_rounded,
                        label: 'Nama',
                        nilai: pelanggan.nama,
                      ),
                      const Divider(height: 1, color: ZWarna.batas),
                      _BarisInfo(
                        ikon: Icons.mail_outline_rounded,
                        label: 'Email',
                        nilai: pelanggan.email.isEmpty ? '-' : pelanggan.email,
                      ),
                      const Divider(height: 1, color: ZWarna.batas),
                      _BarisInfo(
                        ikon: Icons.phone_outlined,
                        label: 'Nomor HP',
                        nilai: (pelanggan.noHp ?? '').trim().isEmpty
                            ? 'Belum diisi'
                            : pelanggan.noHp!,
                        samar: (pelanggan.noHp ?? '').trim().isEmpty,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _Kartu(
                  judul: 'Belanja',
                  anak: Column(
                    children: [
                      _MenuAkun(
                        ikon: Icons.receipt_long_outlined,
                        judul: 'Riwayat Pesanan',
                        subjudul: 'Lacak dan kelola pesanan Anda',
                        saatDitekan: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const RiwayatPesananPage()),
                        ),
                      ),
                      const Divider(height: 1, color: ZWarna.batas),
                      _MenuAkun(
                        ikon: Icons.shopping_bag_outlined,
                        judul: 'Keranjang',
                        subjudul: 'Lihat barang yang akan dibeli',
                        saatDitekan: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const KeranjangPage()),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  key: const Key('tombol-keluar-akun'),
                  onPressed: () => _konfirmasiKeluar(context),
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('Keluar dari Akun'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ZWarna.galat,
                    backgroundColor: ZWarna.permukaan,
                    side: const BorderSide(color: ZWarna.galat),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(ZRadius.sedang),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

// Kepala halaman: inisial nama, nama, dan email
class _KartuProfil extends StatelessWidget {
  final Pelanggan pelanggan;

  const _KartuProfil({required this.pelanggan});

  @override
  Widget build(BuildContext context) {
    final nama = pelanggan.nama.trim();
    final inisial = nama.isEmpty ? '?' : nama[0].toUpperCase();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: ZWarna.gradienUtama,
        borderRadius: BorderRadius.circular(ZRadius.besar),
        boxShadow: ZBayangan.aksen,
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: ZWarna.putih,
              shape: BoxShape.circle,
              border: Border.all(
                  color: ZWarna.putih.withValues(alpha: 0.6), width: 3),
            ),
            child: Text(
              inisial,
              style: const TextStyle(
                color: ZWarna.oranye,
                fontSize: 26,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pelanggan.nama,
                  key: const Key('nama-akun'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: ZWarna.putih,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  pelanggan.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: ZWarna.putih.withValues(alpha: 0.9),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: ZWarna.putih.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(ZRadius.penuh),
                  ),
                  child: const Text(
                    'Pembeli',
                    style: TextStyle(
                      color: ZWarna.putih,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Kartu extends StatelessWidget {
  final String judul;
  final Widget anak;
  final Widget? aksi;

  const _Kartu({required this.judul, required this.anak, this.aksi});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      decoration: BoxDecoration(
        color: ZWarna.permukaan,
        borderRadius: BorderRadius.circular(ZRadius.besar),
        border: Border.all(color: ZWarna.batas),
        boxShadow: ZBayangan.halus,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  judul,
                  style: const TextStyle(
                    color: ZWarna.hitam,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (aksi != null) aksi!,
            ],
          ),
          const SizedBox(height: 4),
          anak,
        ],
      ),
    );
  }
}

class _BarisInfo extends StatelessWidget {
  final IconData ikon;
  final String label;
  final String nilai;
  final bool samar;

  const _BarisInfo({
    required this.ikon,
    required this.label,
    required this.nilai,
    this.samar = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(ikon, size: 20, color: ZWarna.teksSamar),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: ZWarna.teksSamar, fontSize: 12)),
                const SizedBox(height: 2),
                Text(
                  nilai,
                  style: TextStyle(
                    color: samar ? ZWarna.teksNonaktif : ZWarna.hitam,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuAkun extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String subjudul;
  final VoidCallback saatDitekan;

  const _MenuAkun({
    required this.ikon,
    required this.judul,
    required this.subjudul,
    required this.saatDitekan,
  });

  @override
  Widget build(BuildContext context) {
    // Material sendiri agar efek sentuh terlihat di atas kartu berwarna
    return Material(
      type: MaterialType.transparency,
      child: _isi(),
    );
  }

  Widget _isi() {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: saatDitekan,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: ZWarna.oranyeLembut,
          borderRadius: BorderRadius.circular(ZRadius.sedang),
        ),
        child: Icon(ikon, size: 20, color: ZWarna.oranye),
      ),
      title: Text(judul,
          style: const TextStyle(
              color: ZWarna.hitam, fontSize: 14, fontWeight: FontWeight.w600)),
      subtitle: Text(subjudul,
          style: const TextStyle(color: ZWarna.teksSamar, fontSize: 12)),
      trailing: const Icon(Icons.chevron_right_rounded,
          color: ZWarna.teksSamar),
    );
  }
}
