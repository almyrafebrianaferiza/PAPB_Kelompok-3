import 'package:flutter/foundation.dart';

// Konfigurasi Terpusat Aplikasi Zenvorā Mobile
// Tempat tunggal untuk mengubah alamat server, token statis, dan batas waktu timeout.

// Pilihan Alamat Server:
// 1. Emulator Android: 'http://10.0.2.2:8000/api'
// 2. HP Fisik: Ganti dengan IP LAN laptop Anda, misal: 'http://192.168.1.10:8000/api'
// 3. Web AI Studio Cloud Preview: 'http://localhost:3000/api'
// Untuk HP fisik, tentukan IP LAN laptop lewat --dart-define=ALAMAT_SERVER.
const String _alamatServerKustom = String.fromEnvironment('ALAMAT_SERVER');

// Build release tanpa --dart-define tetap menuju server UAS (HTTPS).
const String alamatServerRilis = 'https://zenvora-store.my.id/api';

String get alamatServer {
  if (_alamatServerKustom.isNotEmpty) return _alamatServerKustom;
  if (kReleaseMode) return alamatServerRilis;
  if (kIsWeb) return 'http://127.0.0.1:8000/api';
  if (defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:8000/api';
  }
  return 'http://127.0.0.1:8000/api';
}

/// Menyelaraskan host dan port URL gambar lokal agar dapat diakses dari target
/// platform aktif (Emulator Android, perangkat fisik LAN, Web, atau Desktop).
String? normalisasiUrlGambar(String? rawUrl) {
  if (rawUrl == null) return null;
  final trimmed = rawUrl.trim();
  if (trimmed.isEmpty) return null;

  final parsed = Uri.tryParse(trimmed);
  final server = Uri.tryParse(alamatServer);
  if (parsed == null || server == null || !parsed.hasAuthority) {
    return trimmed;
  }

  const hostLokal = {'localhost', '127.0.0.1', '10.0.2.2'};
  if (hostLokal.contains(parsed.host) && server.host.isNotEmpty) {
    return parsed
        .replace(
          scheme: server.scheme,
          host: server.host,
          port: server.hasPort ? server.port : null,
        )
        .toString();
  }
  return trimmed;
}

// Batas waktu pemanggilan HTTP sebelum melempar BatasWaktuException
const Duration batasWaktu = Duration(seconds: 10);

// Firebase Cloud Messaging (notifikasi push). Diisi lewat --dart-define dari
// Project settings Firebase (lihat docs/notifikasi-fcm.md). Bila kosong,
// notifikasi push dinonaktifkan dan aplikasi tetap berjalan normal.
const String firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY');
const String firebaseAppId = String.fromEnvironment('FIREBASE_APP_ID');
const String firebaseSenderId = String.fromEnvironment('FIREBASE_SENDER_ID');
const String firebaseProjectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

bool get firebaseTerkonfigurasi =>
    firebaseApiKey.isNotEmpty &&
    firebaseAppId.isNotEmpty &&
    firebaseSenderId.isNotEmpty &&
    firebaseProjectId.isNotEmpty;
