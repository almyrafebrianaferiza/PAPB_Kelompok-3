# Menyalakan Notifikasi Push (Firebase Cloud Messaging)

Tanpa langkah di bawah, aplikasi dan backend tetap berjalan normal; hanya
notifikasi push yang nonaktif.

## 1. Buat proyek Firebase (gratis)

1. Buka <https://console.firebase.google.com> → **Add project**.
2. **Project settings → General → Your apps → Add app → Android**.
   Package name: `id.ac.itsk.zenvora`. File `google-services.json` **tidak perlu**
   dipasang; cukup catat nilai berikut dari halaman yang sama:

| Nilai di Firebase        | Nama `--dart-define`  |
|--------------------------|-----------------------|
| Web API Key              | `FIREBASE_API_KEY`    |
| App ID (`1:...:android:...`) | `FIREBASE_APP_ID` |
| Project number (Sender ID) | `FIREBASE_SENDER_ID` |
| Project ID               | `FIREBASE_PROJECT_ID` |

## 2. Jalankan aplikasi dengan konfigurasi tersebut

```bash
flutter run \
  --dart-define=ALAMAT_SERVER=http://10.0.2.2:8000/api \
  --dart-define=FIREBASE_API_KEY=... \
  --dart-define=FIREBASE_APP_ID=... \
  --dart-define=FIREBASE_SENDER_ID=... \
  --dart-define=FIREBASE_PROJECT_ID=...
```

Saat pertama dibuka, Android 13+ menanyakan izin notifikasi. Setelah diizinkan,
token perangkat terkirim ke `POST /api/perangkat`.

## 3. Hubungkan backend

1. Firebase → **Project settings → Service accounts → Generate new private key**.
2. Simpan file JSON di `backend/storage/app/firebase/` (folder ini di-*ignore* git).
3. Di `backend/.env`:

```env
FCM_KREDENSIAL=storage/app/firebase/nama-file-adminsdk.json
```

Gunakan jalur absolut bila server dijalankan dari folder lain.

## 4. Uji tiga kondisi aplikasi

Ubah status pesanan di panel admin (Konfirmasi Pembayaran, isi resi, atau Tolak
Bukti), lalu amati:

| Kondisi aplikasi | Hasil yang diharapkan |
|---|---|
| **Dibuka** | Notifikasi muncul di atas layar dan rincian pesanan yang terbuka langsung memperbarui status. |
| **Di latar** (tombol Home) | Notifikasi di bilah notifikasi; diketuk → membuka rincian pesanan tersebut. |
| **Ditutup** (di-*swipe* dari daftar aplikasi) | Notifikasi tetap tiba; diketuk → aplikasi terbuka langsung di rincian pesanan. |

> Pada beberapa merek HP (Xiaomi, Oppo, Vivo), aktifkan **Autostart** untuk
> aplikasi agar notifikasi tetap tiba setelah aplikasi ditutup paksa.

## 5. CI (opsional)

Isi **Settings → Secrets and variables → Actions → Variables** dengan
`ALAMAT_SERVER` dan keempat nilai `FIREBASE_*` di atas agar APK dari CI langsung
mendukung notifikasi.
