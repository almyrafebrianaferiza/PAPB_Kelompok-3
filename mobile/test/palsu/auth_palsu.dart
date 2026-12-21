// Repositori akun palsu: satu akun terdaftar di memori, tanpa server.
import 'dart:ui' show VoidCallback;

import 'package:zenvora_mobile/exceptions/galat_api.dart';
import 'package:zenvora_mobile/models/pelanggan.dart';
import 'package:zenvora_mobile/services/repositori_auth.dart';

class RepositoriAuthPalsu implements RepositoriAuth {
  RepositoriAuthPalsu({this.sesi});

  static const email = 'pembeli@zenvora.test';
  static const sandi = 'zenvora2026';

  // Sesi yang "tersimpan" saat aplikasi dibuka; null = belum masuk
  Pelanggan? sesi;
  final List<String> panggilan = [];

  @override
  VoidCallback? saatSesiBerakhir;

  static Pelanggan pembeli() =>
      Pelanggan(id: 1, nama: 'Pembeli Zenvora', email: email);

  @override
  Future<Pelanggan> masuk(String email, String password) async {
    panggilan.add('masuk');
    await Future<void>.delayed(Duration.zero);
    if (email != RepositoriAuthPalsu.email || password != sandi) {
      throw TidakTerautentikasiException('Email atau kata sandi salah');
    }
    return sesi = pembeli();
  }

  @override
  Future<Pelanggan> daftar({
    required String nama,
    required String email,
    required String password,
    required String konfirmasi,
    String? noHp,
  }) async {
    panggilan.add('daftar');
    await Future<void>.delayed(Duration.zero);
    if (email == RepositoriAuthPalsu.email) {
      throw ValidasiException('Data tidak valid', {
        'email': ['Email sudah terdaftar'],
      });
    }
    return sesi = Pelanggan(id: 2, nama: nama, email: email, noHp: noHp);
  }

  @override
  Future<Pelanggan?> pulihkanSesi() async {
    panggilan.add('pulihkanSesi');
    await Future<void>.delayed(Duration.zero);
    return sesi;
  }

  @override
  Future<Pelanggan> ubahProfil({required String nama, String? noHp}) async {
    panggilan.add('ubahProfil');
    await Future<void>.delayed(Duration.zero);
    final lama = sesi;
    if (lama == null) {
      throw TidakTerautentikasiException('Sesi berakhir');
    }
    if (nama.trim().length < 2) {
      throw ValidasiException('Data tidak valid', {
        'nama': ['Nama minimal 2 karakter'],
      });
    }
    return sesi =
        Pelanggan(id: lama.id, nama: nama, email: lama.email, noHp: noHp);
  }

  @override
  Future<void> keluar() async {
    panggilan.add('keluar');
    sesi = null;
  }
}
