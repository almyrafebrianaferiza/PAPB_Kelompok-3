import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../theme/zenvora_warna.dart';

// Foto diperkecil di perangkat sebelum dikirim: sisi terpanjang 1280 px dan
// kualitas JPEG 75% (umumnya 100–300 KB). Hemat kuota & penyimpanan server.
const sisiMaksimalBukti = 1280.0;
const kualitasBukti = 75;
const batasUkuranBukti = 2 * 1024 * 1024; // sama dengan validasi server

typedef PengambilGambar = Future<XFile?> Function(ImageSource sumber);

Future<XFile?> ambilGambarBawaan(ImageSource sumber) => ImagePicker().pickImage(
      source: sumber,
      maxWidth: sisiMaksimalBukti,
      maxHeight: sisiMaksimalBukti,
      imageQuality: kualitasBukti,
    );

class BuktiTerpilih {
  final Uint8List isi;
  final String namaFile;

  const BuktiTerpilih(this.isi, this.namaFile);
}

// Alur lengkap: pilih Kamera/Galeri -> ambil & perkecil -> pratinjau -> kirim.
// Mengembalikan null bila pengguna membatalkan di langkah mana pun.
Future<BuktiTerpilih?> pilihBuktiTransfer(
  BuildContext context, {
  PengambilGambar ambil = ambilGambarBawaan,
}) async {
  final sumber = await showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: ZWarna.permukaan,
    builder: (c) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text('Unggah Bukti Transfer',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          ),
          ListTile(
            leading:
                const Icon(Icons.photo_camera_outlined, color: ZWarna.oranye),
            title: const Text('Ambil Foto dengan Kamera'),
            onTap: () => Navigator.pop(c, ImageSource.camera),
          ),
          ListTile(
            leading:
                const Icon(Icons.photo_library_outlined, color: ZWarna.oranye),
            title: const Text('Pilih dari Galeri'),
            subtitle: const Text('Misalnya tangkapan layar m-banking'),
            onTap: () => Navigator.pop(c, ImageSource.gallery),
          ),
        ],
      ),
    ),
  );
  if (sumber == null || !context.mounted) return null;

  final XFile? foto;
  try {
    foto = await ambil(sumber);
  } on PlatformException catch (e) {
    if (context.mounted) _beriTahu(context, _pesanIzin(e, sumber));
    return null;
  }
  if (foto == null || !context.mounted) return null;

  final isi = await foto.readAsBytes();
  if (!context.mounted) return null;
  if (isi.length > batasUkuranBukti) {
    _beriTahu(context, 'Ukuran foto melebihi 2 MB. Coba ambil ulang.');
    return null;
  }

  final kirim = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Kirim bukti ini?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 320),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.memory(isi, fit: BoxFit.contain),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ukuran ${(isi.length / 1024).toStringAsFixed(0)} KB • '
            'pastikan nominal & tanggal terbaca jelas.',
            style: const TextStyle(fontSize: 11.5, color: ZWarna.teksSekunder),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Ganti Foto'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Kirim Bukti'),
        ),
      ],
    ),
  );
  if (kirim != true) return null;

  return BuktiTerpilih(isi, foto.name.isEmpty ? 'bukti.jpg' : foto.name);
}

String _pesanIzin(PlatformException e, ImageSource sumber) {
  final kamera = sumber == ImageSource.camera;
  if (e.code.contains('access_denied')) {
    return kamera
        ? 'Izin kamera ditolak. Aktifkan di Pengaturan > Aplikasi > Zenvorā.'
        : 'Izin galeri ditolak. Aktifkan di Pengaturan > Aplikasi > Zenvorā.';
  }
  if (e.code == 'no_available_camera') {
    return 'Kamera tidak tersedia di perangkat ini. Pilih dari galeri.';
  }
  return 'Gagal membuka ${kamera ? 'kamera' : 'galeri'}: ${e.message ?? e.code}';
}

void _beriTahu(BuildContext context, String pesan) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
