// Konfigurasi Terpusat Aplikasi Zenvorā Mobile
// Tempat tunggal untuk mengubah alamat server, token statis, dan batas waktu timeout.

// Pilihan Alamat Server:
// 1. Emulator Android: 'http://10.0.2.2:8000/api'
// 2. HP Fisik: Ganti dengan IP LAN laptop Anda, misal: 'http://192.168.1.10:8000/api'
// 3. Web AI Studio Cloud Preview: 'http://localhost:3000/api'
// Alamat server API. Default untuk emulator Android (10.0.2.2 = host).
// Untuk uji di Chrome/desktop: flutter run --dart-define=ALAMAT_SERVER=http://127.0.0.1:8000/api
const String alamatServer = String.fromEnvironment(
  'ALAMAT_SERVER',
  defaultValue: 'http://10.0.2.2:8000/api',
);

// Token statis pembeli sesuai instruksi tugas perkuliahan
const String tokenStatis = 'zenvora-dev-token-2026';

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
