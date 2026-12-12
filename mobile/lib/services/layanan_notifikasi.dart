import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../config/konfigurasi.dart';
import 'penangan_notifikasi.dart';
import 'repositori_toko.dart';

// Penghubung Firebase Cloud Messaging <-> PenanganNotifikasi.
// Semua keputusan "apa yang dilakukan" ada di PenanganNotifikasi (teruji);
// kelas ini hanya menyambungkan aliran pesan dari Firebase.

const _kanalPesanan = AndroidNotificationChannel(
  'pesanan', // sama dengan default_notification_channel_id di AndroidManifest
  'Status Pesanan',
  description: 'Pembayaran diverifikasi, pesanan dikirim, dan lainnya',
  importance: Importance.high,
);

FirebaseOptions get _opsiFirebase => const FirebaseOptions(
      apiKey: firebaseApiKey,
      appId: firebaseAppId,
      messagingSenderId: firebaseSenderId,
      projectId: firebaseProjectId,
    );

// Dipanggil Android di isolate terpisah saat pesan tiba ketika aplikasi di
// latar/ditutup. Notifikasinya sudah ditampilkan sistem; di sini cukup
// memastikan Firebase siap (wajib top-level & tidak di-tree-shake).
@pragma('vm:entry-point')
Future<void> tanganiPesanLatar(RemoteMessage pesan) async {
  await Firebase.initializeApp(options: _opsiFirebase);
}

class LayananNotifikasi {
  final RepositoriToko _api;
  final PenanganNotifikasi _penangan;
  final _lokal = FlutterLocalNotificationsPlugin();

  LayananNotifikasi(this._api, this._penangan);

  PesanNotifikasi _ubah(RemoteMessage m) => PesanNotifikasi(
        judul: m.notification?.title,
        isi: m.notification?.body,
        data: m.data,
      );

  Future<void> mulai() async {
    if (!firebaseTerkonfigurasi || kIsWeb) {
      debugPrint('Notifikasi push nonaktif: konfigurasi Firebase kosong.');
      return;
    }

    try {
      await Firebase.initializeApp(options: _opsiFirebase);
      FirebaseMessaging.onBackgroundMessage(tanganiPesanLatar);

      await _lokal.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(),
        ),
        onDidReceiveNotificationResponse: (r) =>
            _penangan.saatNotifikasiLokalDiketuk(r.payload),
      );
      await _lokal
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(_kanalPesanan);

      final fcm = FirebaseMessaging.instance;
      // Android 13+ & iOS: meminta izin notifikasi ke pengguna
      final izin = await fcm.requestPermission();
      if (izin.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('Pengguna menolak izin notifikasi.');
      }

      // 1) Aplikasi dibuka (foreground)
      FirebaseMessaging.onMessage
          .listen((m) => _penangan.tangani(_ubah(m), KondisiAplikasi.dibuka));
      // 2) Aplikasi di latar, notifikasi diketuk
      FirebaseMessaging.onMessageOpenedApp
          .listen((m) => _penangan.tangani(_ubah(m), KondisiAplikasi.latar));
      // 3) Aplikasi ditutup, dibuka lewat notifikasi
      final awal = await fcm.getInitialMessage();
      if (awal != null) {
        unawaited(_penangan.tangani(_ubah(awal), KondisiAplikasi.ditutup));
      }
      // Notifikasi lokal yang diketuk saat aplikasi sudah ditutup
      final peluncuran = await _lokal.getNotificationAppLaunchDetails();
      if (peluncuran?.didNotificationLaunchApp ?? false) {
        _penangan.saatNotifikasiLokalDiketuk(
            peluncuran!.notificationResponse?.payload);
      }

      // Token registrasi klasik dipakai karena backend mengirim lewat FCM
      // HTTP v1 "message.token". API pengganti (register/onRegistered)
      // menghasilkan Installation ID untuk mekanisme kirim yang berbeda.
      // ignore: deprecated_member_use
      final token = await fcm.getToken();
      if (token != null) await _daftarkan(token);
      // ignore: deprecated_member_use
      fcm.onTokenRefresh.listen(_daftarkan);
    } catch (e) {
      // Notifikasi bersifat tambahan: kegagalannya tidak boleh menghentikan app
      debugPrint('Notifikasi push gagal disiapkan: $e');
    }
  }

  Future<void> _daftarkan(String token) async {
    try {
      await _api.daftarkanPerangkat(token, defaultTargetPlatform.name);
    } catch (e) {
      debugPrint('Token FCM belum terdaftar (dicoba lagi saat dibuka): $e');
    }
  }

  Future<void> tampilkanLokal(String judul, String isi, int? idPesanan) =>
      _lokal.show(
        id: idPesanan ?? DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title: judul,
        body: isi,
        payload: idPesanan?.toString(),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _kanalPesanan.id,
            _kanalPesanan.name,
            channelDescription: _kanalPesanan.description,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
      );
}
