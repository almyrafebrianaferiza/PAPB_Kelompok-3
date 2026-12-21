import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/penyedia_auth.dart';
import '../theme/zenvora_warna.dart';

// Formulir ubah nama dan nomor HP. Email tampil tetapi tidak bisa diubah
// karena dipakai untuk masuk. Kembali dengan nilai true bila tersimpan.
class UbahProfilPage extends StatefulWidget {
  const UbahProfilPage({super.key});

  @override
  State<UbahProfilPage> createState() => _UbahProfilPageState();
}

class _UbahProfilPageState extends State<UbahProfilPage> {
  final _kunciForm = GlobalKey<FormState>();
  late final TextEditingController _pengontrolNama;
  late final TextEditingController _pengontrolHp;

  @override
  void initState() {
    super.initState();
    final pelanggan = context.read<PenyediaAuth>().pelanggan;
    _pengontrolNama = TextEditingController(text: pelanggan?.nama ?? '');
    _pengontrolHp = TextEditingController(text: pelanggan?.noHp ?? '');
  }

  @override
  void dispose() {
    _pengontrolNama.dispose();
    _pengontrolHp.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    FocusScope.of(context).unfocus();
    if (!_kunciForm.currentState!.validate()) return;
    final berhasil = await context.read<PenyediaAuth>().ubahProfil(
          nama: _pengontrolNama.text,
          noHp: _pengontrolHp.text,
        );
    if (berhasil && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<PenyediaAuth>();
    final email = auth.pelanggan?.email ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Ubah Profil')),
      body: SafeArea(
        child: Form(
          key: _kunciForm,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: ZWarna.permukaan,
                  borderRadius: BorderRadius.circular(ZRadius.besar),
                  border: Border.all(color: ZWarna.batas),
                  boxShadow: ZBayangan.halus,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      key: const Key('isian-nama-profil'),
                      controller: _pengontrolNama,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      maxLength: 100,
                      style:
                          const TextStyle(color: ZWarna.hitam, fontSize: 14),
                      decoration: dekorasiInput(
                        label: 'Nama',
                        petunjuk: 'Nama yang tampil di akun Anda',
                        awalan:
                            const Icon(Icons.person_outline_rounded, size: 20),
                        pesanGalat: auth.errorKolom('nama'),
                      ),
                      validator: (nilai) {
                        final teks = (nilai ?? '').trim();
                        if (teks.isEmpty) return 'Nama wajib diisi';
                        if (teks.length < 2) return 'Nama minimal 2 karakter';
                        return null;
                      },
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      key: const Key('isian-hp-profil'),
                      controller: _pengontrolHp,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _simpan(),
                      maxLength: 20,
                      style:
                          const TextStyle(color: ZWarna.hitam, fontSize: 14),
                      decoration: dekorasiInput(
                        label: 'Nomor HP (opsional)',
                        petunjuk: '08xxxxxxxxxx',
                        awalan: const Icon(Icons.phone_outlined, size: 20),
                        pesanGalat: auth.errorKolom('no_hp'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      initialValue: email,
                      enabled: false,
                      style: const TextStyle(
                          color: ZWarna.teksSamar, fontSize: 14),
                      decoration: dekorasiInput(
                        label: 'Email',
                        awalan:
                            const Icon(Icons.mail_outline_rounded, size: 20),
                      ).copyWith(
                        helperText: 'Email dipakai untuk masuk dan tidak '
                            'dapat diubah.',
                      ),
                    ),
                  ],
                ),
              ),
              if (auth.pesan != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: ZWarna.galatLembut,
                    borderRadius: BorderRadius.circular(ZRadius.sedang),
                    border: Border.all(
                        color: ZWarna.galat.withValues(alpha: 0.25)),
                  ),
                  child: Text(
                    auth.pesan!,
                    key: const Key('pesan-profil'),
                    style: const TextStyle(color: ZWarna.galat, fontSize: 13),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              ElevatedButton(
                key: const Key('tombol-simpan-profil'),
                style: tombolUtama(),
                onPressed: auth.sedangProses ? null : _simpan,
                child: auth.sedangProses
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: ZWarna.putih),
                      )
                    : const Text('Simpan Perubahan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
