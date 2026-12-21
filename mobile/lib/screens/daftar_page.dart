import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/penyedia_auth.dart';
import '../theme/zenvora_warna.dart';

final RegExp _polaEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

class DaftarPage extends StatefulWidget {
  const DaftarPage({super.key});

  @override
  State<DaftarPage> createState() => _DaftarPageState();
}

class _DaftarPageState extends State<DaftarPage> {
  final _kunciForm = GlobalKey<FormState>();
  final _pengontrolNama = TextEditingController();
  final _pengontrolEmail = TextEditingController();
  final _pengontrolHp = TextEditingController();
  final _pengontrolSandi = TextEditingController();
  final _pengontrolKonfirmasi = TextEditingController();
  bool _sembunyikanSandi = true;

  @override
  void initState() {
    super.initState();
    // Pesan dari layar sebelumnya (mis. galat masuk) tidak relevan di sini
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<PenyediaAuth>().hapusPesan();
    });
  }

  @override
  void dispose() {
    _pengontrolNama.dispose();
    _pengontrolEmail.dispose();
    _pengontrolHp.dispose();
    _pengontrolSandi.dispose();
    _pengontrolKonfirmasi.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    if (!_kunciForm.currentState!.validate()) return;
    final auth = context.read<PenyediaAuth>();
    final navigator = Navigator.of(context);
    final berhasil = await auth.daftar(
      nama: _pengontrolNama.text,
      email: _pengontrolEmail.text,
      password: _pengontrolSandi.text,
      konfirmasi: _pengontrolKonfirmasi.text,
      noHp: _pengontrolHp.text,
    );
    // Daftar langsung masuk; tutup layar ini agar penjaga sesi menampilkan katalog
    if (berhasil && mounted) navigator.pop();
  }

  InputDecoration _dekorasi(
          PenyediaAuth auth, String label, String kolom, IconData ikon) =>
      dekorasiInput(
        label: label,
        awalan: Icon(ikon, size: 20),
        pesanGalat: auth.errorKolom(kolom),
      );

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<PenyediaAuth>();

    return Scaffold(
      backgroundColor: ZWarna.latar,
      appBar: AppBar(title: const Text('Daftar Akun')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: ZWarna.permukaan,
                  borderRadius: BorderRadius.circular(ZRadius.ekstra),
                  border: Border.all(color: ZWarna.batas),
                  boxShadow: ZBayangan.halus,
                ),
                child: Form(
                  key: _kunciForm,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Buat akun baru',
                        style: TextStyle(
                          color: ZWarna.hitam,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Daftar untuk menikmati belanja mudah di Zenvorā.',
                        style: TextStyle(
                          color: ZWarna.teksSamar,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 22),
                      TextFormField(
                        key: const Key('isian-nama'),
                        controller: _pengontrolNama,
                        textInputAction: TextInputAction.next,
                        style:
                            const TextStyle(color: ZWarna.hitam, fontSize: 14),
                        decoration: _dekorasi(
                            auth, 'Nama lengkap', 'nama', Icons.person_outline),
                        validator: (nilai) => (nilai ?? '').trim().isEmpty
                            ? 'Nama wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const Key('isian-email'),
                        controller: _pengontrolEmail,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        style:
                            const TextStyle(color: ZWarna.hitam, fontSize: 14),
                        decoration: _dekorasi(
                            auth, 'Email', 'email', Icons.mail_outline),
                        validator: (nilai) {
                          final teks = (nilai ?? '').trim();
                          if (teks.isEmpty) return 'Email wajib diisi';
                          if (!_polaEmail.hasMatch(teks)) {
                            return 'Format email tidak valid';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const Key('isian-hp'),
                        controller: _pengontrolHp,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        style:
                            const TextStyle(color: ZWarna.hitam, fontSize: 14),
                        decoration: _dekorasi(auth, 'No. HP (opsional)',
                            'no_hp', Icons.phone_outlined),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const Key('isian-sandi'),
                        controller: _pengontrolSandi,
                        obscureText: _sembunyikanSandi,
                        textInputAction: TextInputAction.next,
                        style:
                            const TextStyle(color: ZWarna.hitam, fontSize: 14),
                        decoration: dekorasiInput(
                          label: 'Kata sandi (minimal 8 karakter)',
                          awalan: const Icon(Icons.lock_outline, size: 20),
                          akhiran: IconButton(
                            tooltip: _sembunyikanSandi
                                ? 'Tampilkan kata sandi'
                                : 'Sembunyikan kata sandi',
                            icon: Icon(
                              _sembunyikanSandi
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 20,
                            ),
                            onPressed: () => setState(
                                () => _sembunyikanSandi = !_sembunyikanSandi),
                          ),
                          pesanGalat: auth.errorKolom('password'),
                        ),
                        validator: (nilai) {
                          final teks = nilai ?? '';
                          if (teks.isEmpty) return 'Kata sandi wajib diisi';
                          if (teks.length < 8) return 'Minimal 8 karakter';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const Key('isian-konfirmasi'),
                        controller: _pengontrolKonfirmasi,
                        obscureText: _sembunyikanSandi,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _kirim(),
                        style:
                            const TextStyle(color: ZWarna.hitam, fontSize: 14),
                        decoration: dekorasiInput(
                          label: 'Ulangi kata sandi',
                          awalan: const Icon(Icons.lock_outline, size: 20),
                        ),
                        validator: (nilai) => nilai != _pengontrolSandi.text
                            ? 'Kata sandi tidak sama'
                            : null,
                      ),
                      if (auth.pesan != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: ZWarna.galatLembut,
                            borderRadius: BorderRadius.circular(ZRadius.sedang),
                            border: Border.all(
                                color: ZWarna.galat.withValues(alpha: 0.25)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline,
                                  size: 18, color: ZWarna.galat),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  auth.pesan!,
                                  key: const Key('pesan-auth'),
                                  style: const TextStyle(
                                    color: ZWarna.galat,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),
                      ElevatedButton(
                        key: const Key('tombol-daftar'),
                        style: tombolUtama(),
                        onPressed: auth.sedangProses ? null : _kirim,
                        child: auth.sedangProses
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: ZWarna.putih,
                                ),
                              )
                            : const Text('Daftar'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
