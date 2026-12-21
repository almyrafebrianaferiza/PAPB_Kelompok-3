import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/penyedia_auth.dart';
import '../theme/zenvora_warna.dart';
import 'daftar_page.dart';

final RegExp _polaEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

class MasukPage extends StatefulWidget {
  const MasukPage({super.key});

  @override
  State<MasukPage> createState() => _MasukPageState();
}

class _MasukPageState extends State<MasukPage> {
  final _kunciForm = GlobalKey<FormState>();
  final _pengontrolEmail = TextEditingController();
  final _pengontrolSandi = TextEditingController();
  bool _sembunyikanSandi = true;

  @override
  void dispose() {
    _pengontrolEmail.dispose();
    _pengontrolSandi.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    if (!_kunciForm.currentState!.validate()) return;
    // Bila berhasil, penjaga sesi di main.dart otomatis menampilkan katalog
    await context
        .read<PenyediaAuth>()
        .masuk(_pengontrolEmail.text, _pengontrolSandi.text);
  }

  // Server belum punya layanan email, jadi kata sandi direset oleh admin toko.
  void _tampilkanBantuanLupaSandi() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Lupa kata sandi?'),
        content: const Text(
          'Hubungi admin toko Zenvorā dan sebutkan email akun Anda. '
          'Admin akan memberi kata sandi sementara; masuk memakai kata sandi '
          'itu. Kata sandi lama langsung tidak berlaku.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<PenyediaAuth>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _kunciForm,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Zenvorā',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: ZWarna.oranye,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Masuk untuk mulai berbelanja',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: ZWarna.teksSekunder),
                    ),
                    const SizedBox(height: 32),
                    TextFormField(
                      key: const Key('isian-email'),
                      controller: _pengontrolEmail,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.next,
                      decoration: dekorasiInput(
                        label: 'Email',
                        awalan: const Icon(Icons.mail_outline, size: 20),
                        pesanGalat: auth.errorKolom('email'),
                      ),
                      validator: (nilai) {
                        final teks = (nilai ?? '').trim();
                        if (teks.isEmpty) return 'Email wajib diisi';
                        if (!_polaEmail.hasMatch(teks)) {
                          return 'Format email tidak valid';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const Key('isian-sandi'),
                      controller: _pengontrolSandi,
                      obscureText: _sembunyikanSandi,
                      autofillHints: const [AutofillHints.password],
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _kirim(),
                      decoration: dekorasiInput(
                        label: 'Kata sandi',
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
                      validator: (nilai) => (nilai == null || nilai.isEmpty)
                          ? 'Kata sandi wajib diisi'
                          : null,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        key: const Key('tautan-lupa-sandi'),
                        onPressed: _tampilkanBantuanLupaSandi,
                        child: const Text('Lupa kata sandi?'),
                      ),
                    ),
                    if (auth.pesan != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        auth.pesan!,
                        key: const Key('pesan-auth'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: ZWarna.galat),
                      ),
                    ],
                    const SizedBox(height: 12),
                    ElevatedButton(
                      key: const Key('tombol-masuk'),
                      style: tombolUtama(),
                      onPressed: auth.sedangProses ? null : _kirim,
                      child: auth.sedangProses
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Masuk'),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      key: const Key('tautan-daftar'),
                      onPressed: auth.sedangProses
                          ? null
                          : () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const DaftarPage(),
                                ),
                              ),
                      child: const Text('Belum punya akun? Daftar'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
