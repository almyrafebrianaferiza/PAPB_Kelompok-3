import 'dart:ui' show VoidCallback;

import '../models/pelanggan.dart';

// Kontrak akun pembeli (JWT). Dipisah dari RepositoriToko supaya provider
// akun dapat diuji dengan repositori palsu tanpa server.
abstract interface class RepositoriAuth {
  // Dipanggil saat server menolak token di permintaan biasa (kedaluwarsa/dicabut)
  set saatSesiBerakhir(VoidCallback? aksi);

  Future<Pelanggan> daftar({
    required String nama,
    required String email,
    required String password,
    required String konfirmasi,
    String? noHp,
  });

  Future<Pelanggan> masuk(String email, String password);

  // Memulihkan sesi dari token tersimpan; null bila tidak ada sesi yang sah
  Future<Pelanggan?> pulihkanSesi();

  Future<void> keluar();
}
