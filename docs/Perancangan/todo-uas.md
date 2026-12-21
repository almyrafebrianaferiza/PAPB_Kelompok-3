# todo-uas.md — Rencana Eksekusi UAS Zenvora (PAPB + Sistem Terdistribusi)

> Acuan: dokumen PBL UAS dari dosen (Server 1 Nginx round robin → Server 2 dan Server 3; DB Server 2 primary, Server 3 replika; JWT; payment gateway sandbox dengan webhook; Swagger; APK release ke alamat proxy).
>
> **Cara memakai berkas ini**
> - Kerjakan berurutan. Tiap langkah punya: **Tujuan**, **Perintah** (urutan kerja + perintah terminal), **Verifikasi**, dan **Commit**.
> - **Satu langkah = satu commit.** Sebelum commit backend: `php artisan test --compact` dan `vendor/bin/pint --dirty --format agent`. Sebelum commit mobile: `flutter analyze` dan `flutter test`.
> - Tandai `[x]` hanya bila **Verifikasi** benar-benar dijalankan dan hasilnya sesuai.
> - ★ = wajib (jalur kritis), ◇ = nilai tambah (setelah semua ★ selesai).
> - Langkah yang dibantu AI dicatat di `docs/log-ai.md`.
> - Kunci rahasia (Midtrans server key, `JWT_SECRET`, password DB) **hanya di `.env`**, tidak pernah di-commit, tidak pernah di Flutter.
> - Perintah backend dijalankan dari folder `backend/`, perintah mobile dari `mobile/`, kecuali disebut lain. Perintah server dijalankan lewat SSH di server yang disebut (S1/S2/S3).
> - Placeholder: `<domain>` = domain proxy, `<S1>`/`<S2>`/`<S3>` = IP **privat** server (pakai IP publik bila penyedia tidak punya jaringan privat).

---

## Ringkasan progres

| Fase | Isi | Langkah | Status |
|---|---|---|---|
| A | Persiapan | 3 | A1 ✔ A2 ✔ A3 ✔ |
| B | JWT, daftar, login (backend) | 6 | B1 ✔ B2 ✔ B3 ✔ B4 ✔ B5 ✔ B6 ✔ |
| C | Daftar, login, Provider akun (mobile) | 6 | C1 ✔ C2 ✔ C3 ✔ C4 ✔ C5 ✔ C6 ✔ |
| D | Midtrans sandbox + webhook | 9 | D1 ✔ D2 ✔ D3 ✔ D4 ✔ D5 ✔ D6 ✔ D7 ✔ D8 ✔ D9 ✔ |
| E | Pengiriman, riwayat status, log notifikasi | 6 | E1 ✔ E2 ✔ E3 ✔ E4 ✔ E5 ✔ E6 ✔ |
| F | Kode siap dua server | 6 | F1 ✔ F2 ✔ F3 ✔ F4 ✔ F5 ✔ F6 ✔ |
| G | Swagger | 2 | G1 ✔ G2 ✔ |
| H | **Setup 3 VPS** | 13 | sudah jalan (oleh rekan); deploy kode terbaru 21 Des ✔ |
| R | **Perbaikan fungsi** (zona kurir, batas berat, dll.) | 10 | ◐ R1–R3, R5–R10 (R4 menunggu foto; R7 dan R8 tersisa langkah di server) |
| U | **Skenario uji dosen** | 12 | ☐ |
| I | **Deploy aplikasi dan uji kegagalan** | 7 | ☐ |
| J | APK release | 3 | ☐ |
| K | Nilai tambah (k6, Docker) | 2 | ☐ |
| L | Dokumentasi, slide, pengumpulan | 6 | ☐ |

Tonggak: **aplikasi selesai di laptop** = A–G · **VPS siap** = H · **deploy selesai** = I · **siap presentasi** = J dan L.

### Jadwal target (presentasi 22–23 Des 2026)

| Tanggal | Target |
|---|---|
| 17 Des | A, B, sewa VPS + H1–H3 |
| 18 Des | C, D1–D6, H4–H7 |
| 19 Des | D7–D9, E, H8–H13 |
| 20 Des | F, G, I (deploy + uji kegagalan) |
| 21 Des | J, K, L, **pengumpulan LMS paling lambat 23.59 sehari sebelum jadwal kelompok** |

### Dependensi baru (wajib disetujui sebelum dipasang)

| Paket | Tempat | Dipakai di |
|---|---|---|
| `php-open-source-saver/jwt-auth` | backend (Composer) | B1 |
| `flutter_secure_storage` | mobile (pub) | C1 |
| `webview_flutter` **atau** `url_launcher` | mobile (pub) | D7 |

Midtrans dipanggil lewat HTTP client bawaan Laravel (tanpa paket). Swagger UI dimuat dari CDN pada satu halaman Blade (tanpa paket).

---

## Fase A — Persiapan

### [x] A1 ★ Bersihkan kondisi kerja
- **Tujuan**: berkas generate Flutter desktop tidak ikut ke commit fitur; status git bersih sebelum mulai.
- **Perintah**:
  ```bash
  git status
  git diff --ignore-cr-at-eol -- mobile/linux mobile/macos mobile/windows | wc -l   # 0 = hanya beda akhir baris
  git checkout -- mobile/linux mobile/macos mobile/windows                          # buang perubahan generate plugin
  ```
- **Catatan**: `backend/storage/app/public/products/` (5 gambar produk: apple, asus, lenovo, samsung, xiaomi) **jangan dibuang dan jangan di-ignore**. `.gitignore` sudah memutihkannya, migrasi `set_gambar_path_*` merujuk ke berkas itu, dan commit `4b15c48` menghapusnya dari git. Tanpa gambar ini, produk di server hasil `git clone` (H7/H8) tampil tanpa gambar. Gambar dimasukkan kembali ke git di langkah A3.
- **Verifikasi**: `git status` hanya menampilkan `products/` dan berkas rencana ini.
- **Commit**: tidak ada (tidak ada perubahan yang perlu di-commit; berkas generate hanya dikembalikan).

### [x] A3 ★ Kembalikan gambar produk ke repositori
- **Tujuan**: server hasil `git clone` punya gambar produk seed.
- **Perintah**:
  ```bash
  git add backend/storage/app/public/products/
  git status --short            # pastikan hanya 5 png
  ```
- **Verifikasi**: `git ls-files backend/storage/app/public/products` menampilkan 5 berkas. Ukuran total ±5,5 MB; kecilkan dulu bila ingin (opsional).
- **Commit**: `chore(backend): kembalikan gambar produk seed`

### [x] A2 ★ Tambah variabel lingkungan UAS ke `.env.example`
- **Perintah**:
  1. Tambahkan ke `backend/.env.example` (nilai rahasia dikosongkan):
     ```dotenv
     NAMA_SERVER=lokal
     JWT_SECRET=
     JWT_TTL=1440
     MIDTRANS_SERVER_KEY=
     MIDTRANS_CLIENT_KEY=
     MIDTRANS_IS_PRODUCTION=false
     DB_READ_HOST=127.0.0.1
     DB_WRITE_HOST=127.0.0.1
     ```
  2. Salin baris yang sama ke `backend/.env` lokal.
- **Verifikasi**: `git grep -n "SB-Mid-server"` → kosong.
- **Commit**: `chore(backend): siapkan variabel lingkungan UAS`

---

## Fase B — JWT, daftar, login (backend)

### [x] B1 ★ Pasang dan konfigurasi paket JWT
- **Perintah**:
  ```bash
  composer require php-open-source-saver/jwt-auth
  composer show php-open-source-saver/jwt-auth          # pastikan versi mendukung Laravel 13
  php artisan vendor:publish --provider="PHPOpenSourceSaver\JWTAuth\Providers\LaravelServiceProvider"
  php artisan jwt:secret                                 # mengisi JWT_SECRET di .env lokal
  ```
  Lalu di `config/auth.php`:
  - tambah provider `pelanggan` → `driver: eloquent`, `model: App\Models\Pelanggan`;
  - tambah guard `api` → `driver: jwt`, `provider: pelanggan`.
- **Verifikasi**: `php artisan config:show auth.guards.api` menampilkan driver `jwt`.
- **Commit**: `feat(backend): pasang jwt-auth dan guard api`

### [x] B2 ★ Migrasi akun pelanggan
- **Perintah**:
  ```bash
  php artisan make:migration add_akun_to_pelanggan_table --table=pelanggan --no-interaction
  php artisan make:factory PelangganFactory --model=Pelanggan --no-interaction
  ```
  1. Migrasi: tambah `email` (string 150, unique), `password` (string), `no_hp` (string 20, nullable); ubah `token_statis` menjadi nullable.
  2. `app/Models/Pelanggan.php`: extend `Illuminate\Foundation\Auth\User`, implement `JWTSubject` (`getJWTIdentifier()` → id, `getJWTCustomClaims()` → `['peran' => 'pembeli']`), cast `password` → `hashed`, `$hidden = ['password']`.
  3. `PelangganSeeder`: akun uji `pembeli@zenvora.test` / `zenvora2026`.
  ```bash
  php artisan migrate:fresh --seed
  ```
- **Verifikasi**: `php artisan tinker --execute 'echo App\Models\Pelanggan::where("email","pembeli@zenvora.test")->exists();'` → `1`.
- **Commit**: `feat(backend): tambah email dan password pelanggan`

### [x] B3 ★ Endpoint daftar, masuk, profil, keluar, segarkan token
- **Perintah**:
  ```bash
  php artisan make:controller Api/AuthController --no-interaction
  php artisan make:request DaftarRequest --no-interaction
  php artisan make:request MasukRequest --no-interaction
  ```
  1. `DaftarRequest`: `nama` wajib, `email` wajib email unique:pelanggan, `password` min 8 confirmed, `no_hp` opsional.
  2. `MasukRequest`: `email`, `password` wajib.
  3. `AuthController`: `daftar()` (buat akun → 201 + token), `masuk()` (`auth('api')->attempt()` → 200 + token, gagal 401), `saya()`, `keluar()` (`auth('api')->logout()`), `segarkan()` (`auth('api')->refresh()`). Format respons memakai `App\Support\Respons`, isi `{token, tipe: "bearer", kedaluwarsa_detik, pelanggan}`.
  4. `routes/api.php` (di luar grup ber-token):
     ```php
     Route::post('/auth/daftar', [AuthController::class, 'daftar'])->middleware('throttle:10,1');
     Route::post('/auth/masuk', [AuthController::class, 'masuk'])->middleware('throttle:10,1');
     ```
     dan di dalam grup ber-JWT: `GET /auth/saya`, `POST /auth/keluar`, `POST /auth/segarkan`.
- **Verifikasi**:
  ```bash
  php artisan route:list --path=api/auth
  curl -X POST http://127.0.0.1:8000/api/auth/masuk -H "Accept: application/json" -d "email=pembeli@zenvora.test&password=zenvora2026"
  ```
  Login benar → 200 + token; password salah → 401; daftar email ganda → 422.
- **Commit**: `feat(backend): endpoint daftar dan masuk dengan JWT`

### [x] B4 ★ Ganti middleware token statis dengan JWT
- **Perintah**:
  ```bash
  php artisan make:middleware AutentikasiJwt --no-interaction
  ```
  1. `AutentikasiJwt`: ambil pelanggan lewat `auth('api')->user()`; tidak ada/kedaluwarsa/rusak → `Respons::gagal(..., 401)`; set `$request->attributes->set('pelanggan', $pelanggan)` dan `peran` (sama seperti middleware lama, jadi controller lain tidak berubah).
  2. Mutasi `/api/produk` (POST/PUT/DELETE): wajib klaim `peran=admin`. Terbitkan token admin lewat `POST /api/auth/admin/masuk` memakai kredensial admin yang sama dengan web admin (guard `admin` ber-driver `jwt` dengan provider model `User`), atau hapus mutasi produk dari API dan arahkan ke web admin saja (pilih satu, catat di README).
  3. Ganti `AutentikasiTokenStatis::class` di `routes/api.php` dengan `AutentikasiJwt::class`, lalu hapus berkas `AutentikasiTokenStatis.php` dan `config('zenvora.token_*')` yang tidak terpakai.
- **Verifikasi**: tanpa token → 401; token diubah satu karakter → 401; token pembeli ke `POST /api/produk` → 403.
- **Keputusan**: mutasi produk dihapus dari API (hanya web admin); `POST/PUT/DELETE /api/produk` kini 405. Kolom `token_statis`, `SimpanProdukRequest`, dan config token dihapus. Tes lama sudah dipindah ke helper `headerPembeli()` di `tests/TestCase.php` (mengerjakan sebagian B6); `call()` di TestCase otomatis mereset singleton JWT sebelum tiap request.
- **Commit**: `refactor(backend): ganti token statis dengan JWT`

### [x] B5 ★ Matikan `MiddlewareDemo` di produksi
- **Perintah**: di `app/Http/Middleware/MiddlewareDemo.php`, langsung `return $next($request)` bila `! app()->environment('local', 'testing')`.
- **Verifikasi**: tes dengan `app()->detectEnvironment(fn () => 'production')` + header `X-Demo-Error: true` → bukan 500.
- **Commit**: `fix(backend): nonaktifkan pemicu galat demo di produksi`

### [x] B6 ★ Tes fitur auth
- **Perintah**:
  ```bash
  php artisan make:test --phpunit ApiAuthTest --no-interaction
  ```
  1. Di `tests/TestCase.php` buat helper `headerPembeli(?Pelanggan $pelanggan = null): array` yang membuat pelanggan dari factory dan mengembalikan `['Authorization' => 'Bearer '.auth('api')->login($pelanggan)]`.
  2. Ganti semua pemakaian token statis di tes lama dengan helper itu: `grep -rn "zenvora-dev" tests/`.
  3. `ApiAuthTest`: daftar sukses, daftar email ganda 422, masuk sukses, masuk salah 401, endpoint pesanan tanpa token 401, token rusak 401, token pembeli mutasi produk 403.
  4. *Catatan*: `ApiAuthTest` sudah dibuat di B3 (11 tes: daftar, masuk, profil, keluar, segarkan, token palsu). Di B6 tinggal menambah kasus yang bergantung pada middleware baru (endpoint pesanan tanpa token 401, token pembeli mutasi produk 403) dan memigrasi tes lama dari token statis. Di tes yang memanggil beberapa request berturut-turut dengan token berbeda, panggil `mulaiRequestBaru()` (membuang singleton JWT) supaya state antar request tidak bocor.
  ```bash
  php artisan test --compact
  vendor/bin/pint --dirty --format agent
  ```
- **Verifikasi**: semua tes lolos.
- **Commit**: `test(backend): uji daftar, masuk, dan penolakan token`

---

## Fase C — Daftar, login, Provider akun (mobile)

### [x] C1 ★ Penyimpanan token aman
- **Perintah**:
  ```bash
  flutter pub add flutter_secure_storage
  ```
  Buat `lib/services/penyimpanan_token.dart` dengan `simpan(String token)`, `baca()`, `hapus()` memakai `FlutterSecureStorage`.
- **Verifikasi**: `flutter analyze` bersih.
- **Commit**: `feat(mobile): simpan JWT di secure storage`

### [x] C2 ★ Header Authorization dari token login
- **Perintah**:
  1. `lib/services/layanan_api.dart`: `_header()` membaca token dari `PenyimpananToken` (simpan salinan di memori agar tidak membaca storage tiap request).
  2. Tambah fungsi API: `daftar()`, `masuk()`, `saya()`, `keluar()` ke `/auth/...`.
  3. Respons 401 → lempar `TidakTerautentikasiException` (di `lib/exceptions/galat_api.dart`).
  4. Hapus `tokenStatis` dari `lib/config/konfigurasi.dart`.
- **Verifikasi**: `git grep -n "zenvora-dev-token" mobile/lib` → kosong; `flutter analyze` bersih.
- **Commit**: `refactor(mobile): pakai JWT pada setiap permintaan`

### [x] C3 ★ `PenyediaAuth` (Provider akun)
- **Perintah**:
  1. Buat `lib/providers/penyedia_auth.dart` (`ChangeNotifier`): status `belumMasuk / memuat / masuk`, data `pelanggan`, pesan galat; metode `pulihkanSesi()` (baca token → `GET /auth/saya`), `masuk()`, `daftar()`, `keluar()` (hapus token + kosongkan keranjang).
  2. Daftarkan di `MultiProvider` pada `lib/main.dart`, dan panggil `pulihkanSesi()` saat aplikasi dibuka.
  3. Saat `TidakTerautentikasiException` muncul dari penyedia lain → panggil `keluar()`.
- **Commit**: `feat(mobile): provider akun untuk sesi pembeli`

### [x] C4 ★ Layar masuk
- **Perintah**: buat `lib/screens/masuk_page.dart`: `Form` email + password (validasi format email dan wajib isi), tombol masuk dengan indikator memuat (`Consumer<PenyediaAuth>`), pesan galat 401 "Email atau kata sandi salah", tautan ke layar daftar. Gaya mengikuti `lib/theme/zenvora_warna.dart`.
- **Commit**: `feat(mobile): layar masuk`

### [x] C5 ★ Layar daftar + gerbang sesi
- **Perintah**:
  1. Buat `lib/screens/daftar_page.dart`: nama, email, no HP, kata sandi, konfirmasi; galat 422 ditampilkan per kolom.
  2. Di `lib/main.dart`, `home` memakai `Selector<PenyediaAuth, StatusAuth>`: `memuat` → splash, `belumMasuk` → `MasukPage`, `masuk` → `KatalogPage`.
  3. Tombol keluar di AppBar katalog.
- **Verifikasi**: jalankan `flutter run --dart-define=ALAMAT_SERVER=http://10.0.2.2:8000/api`; daftar → otomatis masuk; tutup lalu buka aplikasi → tetap masuk; keluar → kembali ke layar masuk.
- **Commit**: `feat(mobile): layar daftar dan gerbang sesi`

### [x] C6 ★ Tes mobile auth
- **Perintah**:
  1. Tambah metode auth ke `test/palsu/repositori_palsu.dart`.
  2. Buat `test/uji_auth_test.dart`: masuk sukses mengubah status, masuk gagal menampilkan pesan, keluar menghapus token, gerbang sesi menampilkan layar yang tepat.
  ```bash
  flutter analyze
  flutter test
  ```
- **Commit**: `test(mobile): uji provider akun dan layar masuk`

---

## Fase D — Midtrans sandbox + webhook

> Aturan dosen: status **dibayar hanya berubah lewat notifikasi terverifikasi**; notifikasi ganda tidak boleh mengubah data dua kali; server key hanya di backend.

### [x] D1 ★ Akun dan konfigurasi Midtrans sandbox
- **Perintah**:
  1. Daftar di dashboard Midtrans dengan akun **milik kelompok sendiri**, pilih lingkungan **Sandbox** → *Settings → Access Keys*, salin Server Key dan Client Key ke `backend/.env` (bukan `.env.example`).
  2. `config/services.php`:
     ```php
     'midtrans' => [
         'server_key' => env('MIDTRANS_SERVER_KEY'),
         'client_key' => env('MIDTRANS_CLIENT_KEY'),
         'is_production' => (bool) env('MIDTRANS_IS_PRODUCTION', false),
     ],
     ```
- **Verifikasi**: `php artisan config:show services.midtrans` menampilkan kunci (jangan tangkap layar bagian ini).
- **Commit**: `feat(backend): konfigurasi Midtrans sandbox`

### [x] D2 ★ Tabel `pembayaran` dan `log_notifikasi_pembayaran`
- **Perintah**:
  ```bash
  php artisan make:model Pembayaran -mf --no-interaction
  php artisan make:model LogNotifikasiPembayaran -m --no-interaction
  ```
  1. `pembayaran`: `pesanan_id` (foreign, **unique**), `order_id` (string, **unique**), `snap_token`, `redirect_url`, `gross_amount` (unsignedInteger), `status` (string), `jenis_pembayaran` (nullable), `dibayar_pada` (nullable timestamp), timestamps. Set `protected $table = 'pembayaran'`.
  2. `log_notifikasi_pembayaran`: `order_id` (index), `transaction_status`, `status_code`, `gross_amount` (string), `signature_valid` (bool), `diproses` (bool), `alasan` (nullable), `server` (nama server penerima), `payload` (json), timestamps. Set `$table`.
  3. Relasi `Pesanan::pembayaran()` (hasOne).
  ```bash
  php artisan migrate
  ```
- **Commit**: `feat(backend): tabel pembayaran dan log notifikasi`

### [x] D3 ★ (sisi backend; penyesuaian mobile digabung di D7) Status dibayar hanya dari gateway
- **Perintah**:
  1. `app/Enums/StatusPesanan.php`: `MenungguPembayaran → [Dibayar, Dibatalkan]`; hapus `MenungguKonfirmasi` dari alur (biarkan case untuk data lama bila perlu).
  2. `ServisPesanan::ubahStatus()`: tolak tujuan `dibayar` kecuali dipanggil dari servis webhook (mis. parameter `oleh: 'midtrans'`).
  3. Admin web (`Admin/PesananController`, `UbahStatusRequest`, view `pesanan/show`): hilangkan opsi `dibayar` dan tombol setujui/tolak bukti; mobile: sembunyikan unggah bukti transfer.
  4. Hapus atau nonaktifkan rute `bukti-bayar` (API dan admin) beserta tesnya.
- **Verifikasi**: tes: admin POST status `dibayar` → ditolak; pembeli PATCH `dibayar` → 403.
- **Commit**: `refactor: status dibayar hanya dari payment gateway`

### [x] D4 ★ Buat transaksi Snap
- **Perintah**:
  ```bash
  php artisan make:class Services/ServisMidtrans --no-interaction
  php artisan make:controller Api/PembayaranController --no-interaction
  ```
  1. `ServisMidtrans::buatTransaksi(Pesanan $pesanan)`: `Http::withBasicAuth(server_key, '')->post('https://app.sandbox.midtrans.com/snap/v1/transactions', [...])` dengan `transaction_details` (`order_id` = `nomor_pesanan`, `gross_amount` = `total`), `item_details` (produk + baris ongkir; jumlahnya **harus sama** dengan `gross_amount`), `customer_details`.
  2. URL basis dari `is_production` (sandbox: `app.sandbox.midtrans.com` / `api.sandbox.midtrans.com`).
  3. `PembayaranController::bayar($id)`: pesanan milik pelanggan login dan berstatus `menunggu_pembayaran`; bila `pembayaran` sudah ada → kembalikan token yang sama (idempoten); jika belum → panggil Snap lalu simpan baris `pembayaran`.
  4. Rute ber-JWT: `POST /api/pesanan/{id}/bayar` → `{snap_token, redirect_url}`.
- **Verifikasi**: tes dengan `Http::fake()`: sukses 200; pesanan orang lain 404; status bukan menunggu pembayaran 409; dipanggil dua kali → hanya satu permintaan ke Midtrans.
- **Commit**: `feat(backend): buat transaksi Snap untuk pesanan`

### [x] D5 ★ Endpoint webhook terverifikasi dan idempoten
- **Perintah**:
  ```bash
  php artisan make:controller Api/NotifikasiMidtransController --invokable --no-interaction
  ```
  Rute publik (tanpa JWT): `POST /api/pembayaran/notifikasi`. Urutan logika:
  1. Simpan **setiap** notifikasi ke `log_notifikasi_pembayaran` (payload apa adanya, `server` = `config('app.nama_server')`).
  2. Hitung `hash('sha512', $order_id.$status_code.$gross_amount.$server_key)` dan bandingkan dengan `signature_key` memakai `hash_equals`. Tidak cocok → `signature_valid=false`, balas 403.
  3. Cari pesanan dari `order_id`; tidak ada → log `alasan=pesanan_tidak_ada`, balas 404.
  4. `gross_amount` (dibulatkan ke integer) harus sama dengan `pembayaran.gross_amount`.
  5. Dalam `DB::transaction` + `Pesanan::lockForUpdate()`:
     - `settlement`, atau `capture` dengan `fraud_status=accept` → bila status masih `menunggu_pembayaran`: ubah ke `dibayar`, isi `dibayar_pada`, `jenis_pembayaran`; bila sudah dibayar → log `diproses=false, alasan=ganda`.
     - `expire`, `cancel`, `deny` → bila masih menunggu: `dibatalkan` + kembalikan stok/unit **sekali** (pakai `ServisStok` yang ada).
     - `pending` → hanya dicatat.
  6. Selalu balas 200 untuk notifikasi valid (termasuk ganda) agar Midtrans berhenti mengulang.
  7. (Disarankan) sebelum menandai dibayar, konfirmasi lewat `GET https://api.sandbox.midtrans.com/v2/{order_id}/status`.
- **Commit**: `feat(backend): webhook Midtrans dengan verifikasi signature`

### [x] D6 ★ Tes webhook
- **Perintah**:
  ```bash
  php artisan make:test --phpunit NotifikasiMidtransTest --no-interaction
  ```
  Kasus: signature salah → 403 + log `signature_valid=false`; settlement → dibayar; settlement dua kali → status, stok, dan baris `pembayaran` berubah sekali, log ada dua baris; nominal tidak cocok → ditolak; expire → dibatalkan + stok kembali sekali.
  ```bash
  php artisan test --compact --filter=NotifikasiMidtransTest
  ```
- **Commit**: `test(backend): uji webhook ganda dan signature`

### [x] D7 ★ Pembayaran di mobile (dipakai `url_launcher`: halaman Snap dibuka di browser, tanpa `PembayaranPage`)
- **Perintah**:
  ```bash
  flutter pub add webview_flutter     # atau: flutter pub add url_launcher
  ```
  1. `layanan_api.dart`: `bayarPesanan(id)` → `POST /pesanan/{id}/bayar`.
  2. Buat `lib/screens/pembayaran_page.dart`: membuka `redirect_url` di WebView; tutup halaman saat URL berisi `finish`/`unfinish`/`error` (atau saat tombol kembali).
  3. Di `rincian_pesanan_page.dart`: tombol **Bayar** untuk status `menunggu_pembayaran`; setelah checkout langsung arahkan ke pembayaran.
- **Commit**: `feat(mobile): bayar pesanan lewat Midtrans Snap`

### [x] D8 ★ Baca ulang status setelah bayar
- **Perintah**: setelah `PembayaranPage` ditutup, `PenyediaPesanan` memuat ulang rincian dari server (jangan menandai dibayar di perangkat); tambah `RefreshIndicator` (tarik untuk menyegarkan) dan pesan "Menunggu konfirmasi pembayaran" bila masih `menunggu_pembayaran`.
- **Commit**: `feat(mobile): muat ulang status setelah pembayaran`

### [x] D9 ★ Uji ujung ke ujung lokal dengan tunnel
- **Perintah**:
  ```bash
  php artisan serve --host=0.0.0.0
  cloudflared tunnel --url http://localhost:8000     # atau: ngrok http 8000
  ```
  1. Dashboard sandbox → *Settings → Payment* → **Notification URL** = `https://<alamat-tunnel>/api/pembayaran/notifikasi`.
  2. Dari aplikasi: checkout → Bayar → pilih metode (mis. VA BCA) → bayar lewat **Midtrans Payment Simulator** sandbox.
  3. Dashboard Midtrans → transaksi → kirim ulang notifikasi.
- **Verifikasi**: status pesanan berubah ke `dibayar` hanya setelah notifikasi masuk; notifikasi ulang tercatat di log tapi data tidak berubah lagi.
- **Commit**: `docs: catat langkah uji pembayaran sandbox` (README bagian pengujian)

---

## Fase E — Pengiriman, riwayat status, log notifikasi

### [x] E1 ★ Tabel `riwayat_status_pesanan`
- **Perintah**:
  ```bash
  php artisan make:model RiwayatStatusPesanan -m --no-interaction
  ```
  1. Kolom: `pesanan_id` (foreign), `status_dari` (nullable), `status_ke`, `oleh` (`pembeli`/`admin`/`sistem`/`midtrans`), `catatan` (nullable), `created_at`. `$table = 'riwayat_status_pesanan'`.
  2. `Pesanan::riwayatStatus()` (hasMany, urut waktu).
  3. Catat di: `ServisCheckout` (status awal, `status_dari = null`), `ServisPesanan::ubahStatus()` (tambah parameter `oleh`), webhook (D5).
- **Commit**: `feat(backend): catat riwayat status pesanan`

### [x] E2 ★ Riwayat dan resi di API rincian pesanan
- **Perintah**: `Api/PesananController::show()` menambah `riwayat_status` (`status_ke`, `oleh`, `catatan`, `waktu`), `nomor_resi`, `kurir`, `pembayaran.status`; eager-load agar tidak N+1. Perbarui `ApiPesananTest`.
- **Commit**: `feat(backend): sertakan riwayat status di rincian pesanan`

### [x] E3 ★ Layar lacak pesanan (linimasa)
- **Perintah**:
  1. `lib/models/rincian_pesanan.dart`: parse `riwayat_status`, `nomor_resi`.
  2. Buat `lib/widgets/linimasa_status.dart` (titik + garis vertikal, status, waktu, catatan).
  3. Pasang di `rincian_pesanan_page.dart` di bawah ringkasan, plus kartu nomor resi bila status `dikirim`/`selesai`.
- **Commit**: `feat(mobile): linimasa lacak pesanan`

### [x] E4 ★ Riwayat status dan pemrosesan pengiriman di admin
- **Perintah**: `admin/pesanan/show.blade.php`: bagian **Riwayat status** (tabel waktu, dari → ke, oleh); tombol aksi hanya untuk transisi sah: `dibayar → diproses`, `diproses → dikirim` (form nomor resi wajib), status pembayaran Midtrans tampil read-only.
- **Commit**: `feat(admin): riwayat status dan pemrosesan pengiriman`

### [x] E5 ★ Halaman log notifikasi pembayaran
- **Perintah**:
  ```bash
  php artisan make:controller Admin/LogNotifikasiController --no-interaction
  ```
  1. Rute admin `GET admin/log-notifikasi` (`admin.log-notifikasi.index`).
  2. View `admin/log-notifikasi/index.blade.php`: tabel waktu, order_id, transaction_status, signature valid (badge), diproses/ganda, server penerima; filter (semua / tidak valid / ganda) dan cari order_id; paginasi memakai partial yang ada.
  3. Tambah menu di `admin/layouts/sidebar.blade.php`.
- **Commit**: `feat(admin): halaman log notifikasi pembayaran`

### [x] E6 ★ Tes fitur E1–E5
- **Perintah**:
  ```bash
  php artisan make:test --phpunit RiwayatStatusTest --no-interaction
  php artisan make:test --phpunit AdminLogNotifikasiTest --no-interaction
  php artisan test --compact
  ```
  Kasus: checkout membuat 1 baris riwayat; tiap ubah status menambah 1 baris; rincian API memuat riwayat; halaman log tanpa login dialihkan; filter "tidak valid" hanya menampilkan signature salah.
- **Commit**: `test: uji riwayat status dan log notifikasi`

---

## Fase F — Kode siap dua server

### [x] F1 ★ Header penanda server
- **Perintah**:
  ```bash
  php artisan make:middleware TandaiServer --no-interaction
  ```
  1. `config/app.php`: `'nama_server' => env('NAMA_SERVER', 'lokal')`.
  2. Middleware: `$response->headers->set('X-Served-By', config('app.nama_server'))`.
  3. `bootstrap/app.php`: `$middleware->append(TandaiServer::class);` (berlaku untuk API dan web).
- **Verifikasi**: `curl -I http://127.0.0.1:8000/api/produk` memuat `X-Served-By: lokal`.
- **Commit**: `feat(backend): header penanda server di setiap respons`

### [x] F2 ★ Koneksi baca/tulis terpisah
- **Perintah**: di `config/database.php` koneksi `mysql`, ganti `host` dengan:
  ```php
  'read' => ['host' => [env('DB_READ_HOST', env('DB_HOST', '127.0.0.1'))]],
  'write' => ['host' => [env('DB_WRITE_HOST', env('DB_HOST', '127.0.0.1'))]],
  'sticky' => true,
  ```
  `sticky` membuat pembacaan setelah penulisan dalam satu request diarahkan ke primary (mencegah data "belum ada" karena jeda replikasi).
- **Verifikasi**: `php artisan test --compact` tetap lolos; aplikasi lokal jalan normal.
- **Commit**: `feat(backend): pisahkan koneksi baca dan tulis database`

### [x] F3 ★ Session, cache, queue di database bersama
- **Perintah**:
  ```bash
  php artisan session:table   # lewati bila migrasi sessions sudah ada di 0001_01_01_000000
  ```
  `.env.example` dan `.env`: `SESSION_DRIVER=database`, `CACHE_STORE=database`, `QUEUE_CONNECTION=database`.
- **Alasan**: kalau `file`, sesi admin hanya ada di satu server dan login terlempar saat round robin pindah.
- **Commit**: `chore(backend): session dan cache memakai database bersama`

### [x] F4 ★ Berkas unggahan dapat dibaca kedua server
- **Perintah**: tidak ada perubahan kode. Tulis catatan di `infra/README.md`: folder `backend/storage/app/public` di S2 diekspor lewat NFS ke S3 (dikerjakan di H9).
- **Commit**: `docs(infra): catat penyimpanan bersama untuk unggahan`

### [x] F5 ★ Endpoint kesehatan
- **Perintah**:
  ```bash
  php artisan make:controller Api/KesehatanController --invokable --no-interaction
  ```
  `GET /api/kesehatan` (publik) → `{server, waktu, db_baca_ok, db_tulis_ok}`: baca memakai `DB::connection('mysql')->select('select 1')`, tulis memakai `DB::connection('mysql')->getPdo()` (koneksi write). Tanpa data rahasia.
- **Verifikasi**: `curl http://127.0.0.1:8000/api/kesehatan`.
- **Commit**: `feat(backend): endpoint kesehatan per server`

### [x] F6 ★ Skrip deploy
- **Perintah**: buat `infra/deploy.sh`:
  ```bash
  #!/usr/bin/env bash
  set -euo pipefail
  cd /var/www/zenvora
  git pull --ff-only
  cd backend
  composer install --no-dev --optimize-autoloader --no-interaction
  if [ "${PERAN:-}" = "primary" ]; then php artisan migrate --force; fi
  php artisan config:cache && php artisan route:cache && php artisan view:cache
  sudo systemctl reload php8.3-fpm
  ```
  Dipanggil `PERAN=primary ./infra/deploy.sh` di S2, `./infra/deploy.sh` di S3.
- **Commit**: `chore(infra): skrip deploy server aplikasi`

---

## Fase G — Swagger

### [x] G1 ★ Perbarui spesifikasi OpenAPI
- **Perintah**:
  1. Salin `docs/postman/openapi.json` ke `backend/public/openapi.json` (sumber utama mulai sekarang).
  2. Tambah `components.securitySchemes.bearerAuth` (`type: http, scheme: bearer, bearerFormat: JWT`) dan `security` global.
  3. Tambah endpoint: `/auth/daftar`, `/auth/masuk`, `/auth/saya`, `/auth/keluar`, `/auth/segarkan`, `/pesanan/{id}/bayar`, `/pembayaran/notifikasi` (tanpa security), `/kesehatan` (tanpa security); hapus endpoint bukti bayar; `servers` = `https://<domain>/api` dan `http://127.0.0.1:8000/api`.
- **Verifikasi**: tempel ke https://editor.swagger.io → tanpa galat.
- **Commit**: `docs(api): perbarui OpenAPI untuk JWT dan pembayaran`

### [x] G2 ★ Halaman Swagger UI
- **Perintah**:
  1. Buat `resources/views/swagger.blade.php` yang memuat `swagger-ui-dist` dari CDN (`swagger-ui.css` + `swagger-ui-bundle.js`) dan `SwaggerUIBundle({ url: '/openapi.json', dom_id: '#swagger-ui' })`.
  2. `routes/web.php`: `Route::view('/api/documentation', 'swagger')->name('swagger');`
- **Verifikasi**: buka `http://127.0.0.1:8000/api/documentation` → *Authorize* dengan JWT → *Try it out* `GET /pesanan` berhasil.
- **Commit**: `feat(backend): halaman Swagger UI`

> **Tonggak 1 — aplikasi selesai di laptop**: A–G semua `[x]`, `php artisan test` dan `flutter test` lolos, satu alur daftar → bayar sandbox → diterima berhasil lewat tunnel.

---

## Fase H — Setup 3 VPS

> Topologi: **S1** Nginx (publik 80/443) · **S2** Laravel + MySQL primary · **S3** Laravel + MySQL replika. Ubuntu 24.04 LTS, satu penyedia, satu region. Catat IP di tabel ini (IP boleh di README, password jangan).

| Server | IP publik | IP privat | Peran |
|---|---|---|---|
| S1 | | | Nginx load balancer |
| S2 | | | Laravel + MySQL primary |
| S3 | | | Laravel + MySQL replika |

### [ ] H1 ★ Sewa 3 VPS dan domain
- **Perintah**:
  1. Sewa 3 VPS Ubuntu 24.04 LTS (S1 ≥1 GB RAM; S2 dan S3 ≥2 GB RAM), satu region, aktifkan jaringan privat/VPC bila ada.
  2. Saat membuat VPS, tempel **kunci publik SSH** laptop (`ssh-keygen -t ed25519` lalu isi `~/.ssh/id_ed25519.pub`).
  3. DNS domain: A record `<domain>` → IP publik S1.
  4. Isi tabel IP di atas.
- **Verifikasi**: `ssh root@<ip-publik-S1>` (dan S2, S3) berhasil; `nslookup <domain>` → IP S1.

### [ ] H2 ★ Pengamanan dasar (jalankan di S1, S2, S3)
- **Perintah**:
  ```bash
  apt update && apt upgrade -y
  timedatectl set-timezone Asia/Jakarta
  hostnamectl set-hostname s1            # s2 / s3 di server masing-masing
  adduser zenvora && usermod -aG sudo zenvora
  rsync --archive --chown=zenvora:zenvora ~/.ssh /home/zenvora
  # /etc/ssh/sshd_config: PasswordAuthentication no, PermitRootLogin no
  systemctl restart ssh
  apt install -y fail2ban                # ◇
  ```
  Uji login baru `ssh zenvora@<ip>` di terminal **lain** sebelum menutup sesi root.
- **Verifikasi**: login password ditolak; `timedatectl` sama di ketiganya (jam penting untuk `exp` JWT dan log).

### [ ] H3 ★ Firewall `ufw`
- **Perintah**:
  ```bash
  # S1
  sudo ufw allow OpenSSH && sudo ufw allow 80/tcp && sudo ufw allow 443/tcp && sudo ufw enable
  # S2
  sudo ufw allow OpenSSH
  sudo ufw allow from <S1> to any port 80 proto tcp
  sudo ufw allow from <S3> to any port 3306 proto tcp
  sudo ufw allow from <S3> to any port 2049          # NFS
  sudo ufw enable
  # S3
  sudo ufw allow OpenSSH
  sudo ufw allow from <S1> to any port 80 proto tcp
  sudo ufw enable
  ```
  Tulis aturan ini ke `infra/firewall.md`.
- **Verifikasi**: `sudo ufw status numbered`; dari laptop `curl -m 5 http://<ip-publik-S2>` gagal.
- **Commit**: `docs(infra): aturan firewall tiap server`

### [ ] H4 ★ Pasang stack aplikasi di S2 dan S3
- **Perintah**:
  ```bash
  sudo apt install -y nginx mysql-server git unzip \
    php8.3-fpm php8.3-cli php8.3-mysql php8.3-mbstring php8.3-xml php8.3-curl \
    php8.3-gd php8.3-zip php8.3-bcmath php8.3-intl
  curl -sS https://getcomposer.org/installer | php && sudo mv composer.phar /usr/local/bin/composer
  sudo mysql_secure_installation
  ```
- **Verifikasi**: `php -v` (8.3), `composer -V`, `mysql --version`, `systemctl status php8.3-fpm nginx mysql`.

### [ ] H5 ★ MySQL primary di S2
- **Perintah**:
  1. `/etc/mysql/mysql.conf.d/mysqld.cnf`:
     ```ini
     bind-address = <S2>
     server-id = 2
     log_bin = mysql-bin
     binlog_format = ROW
     gtid_mode = ON
     enforce_gtid_consistency = ON
     ```
  2. ```bash
     sudo systemctl restart mysql
     sudo mysql
     ```
     ```sql
     CREATE DATABASE zenvora CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
     CREATE USER 'zenvora'@'localhost' IDENTIFIED BY '<pass-app>';
     CREATE USER 'zenvora'@'<S3>' IDENTIFIED BY '<pass-app>';
     GRANT ALL PRIVILEGES ON zenvora.* TO 'zenvora'@'localhost', 'zenvora'@'<S3>';
     CREATE USER 'repl'@'<S3>' IDENTIFIED BY '<pass-repl>';
     GRANT REPLICATION SLAVE ON *.* TO 'repl'@'<S3>';
     FLUSH PRIVILEGES;
     SHOW MASTER STATUS;
     ```
  3. Simpan salinan konfigurasi (tanpa password) ke `infra/mysql/primary.cnf`.
- **Verifikasi**: `SHOW MASTER STATUS` menampilkan berkas binlog; `SELECT @@gtid_mode;` → `ON`.
- **Commit**: `chore(infra): konfigurasi MySQL primary`

### [ ] H6 ★ MySQL replika di S3
- **Perintah** (lakukan **sebelum** migrasi di H7, saat database masih kosong):
  1. `/etc/mysql/mysql.conf.d/mysqld.cnf`:
     ```ini
     bind-address = 127.0.0.1
     server-id = 3
     relay_log = mysql-relay-bin
     gtid_mode = ON
     enforce_gtid_consistency = ON
     read_only = ON
     super_read_only = ON
     ```
  2. ```bash
     sudo systemctl restart mysql
     sudo mysql
     ```
     ```sql
     CHANGE REPLICATION SOURCE TO
       SOURCE_HOST='<S2>', SOURCE_USER='repl', SOURCE_PASSWORD='<pass-repl>',
       SOURCE_AUTO_POSITION=1, GET_SOURCE_PUBLIC_KEY=1;
     START REPLICA;
     SHOW REPLICA STATUS\G
     ```
  3. User aplikasi `zenvora@localhost` dan database `zenvora` dari H5 ikut tereplikasi (binlog sudah aktif saat dibuat). Cek di S3: `SELECT user, host FROM mysql.user;` dan `SHOW DATABASES;`. Jangan membuat user langsung di S3 (`super_read_only` menolaknya); buat di S2.
  4. Simpan salinan konfigurasi ke `infra/mysql/replica.cnf`.
- **Verifikasi**: `Replica_IO_Running: Yes`, `Replica_SQL_Running: Yes`, `Seconds_Behind_Source: 0`. Uji: `CREATE TABLE zenvora.uji (id int);` di S2 → `SHOW TABLES FROM zenvora;` di S3 menampilkannya; `INSERT` di S3 → ditolak; hapus tabel uji di S2.
- **Commit**: `chore(infra): konfigurasi MySQL replika`

### [ ] H7 ★ Deploy Laravel di S2
- **Perintah**:
  ```bash
  sudo mkdir -p /var/www && sudo chown zenvora:zenvora /var/www
  git clone <url-repo> /var/www/zenvora        # repo privat: pakai deploy key
  cd /var/www/zenvora/backend
  composer install --no-dev --optimize-autoloader
  cp .env.example .env && php artisan key:generate
  ```
  1. `.env`: `APP_ENV=production`, `APP_DEBUG=false`, `APP_URL=https://<domain>`, `NAMA_SERVER=server-2`, `DB_DATABASE=zenvora`, `DB_USERNAME=zenvora`, `DB_PASSWORD=<pass-app>`, `DB_WRITE_HOST=127.0.0.1`, `DB_READ_HOST=127.0.0.1`, `JWT_SECRET` (`php artisan jwt:secret`), `MIDTRANS_*`, `SESSION_DRIVER=database`, `CACHE_STORE=database`.
  2. ```bash
     php artisan migrate --force --seed
     php artisan storage:link
     sudo chown -R www-data:www-data storage bootstrap/cache
     php artisan config:cache && php artisan route:cache && php artisan view:cache
     ```
  3. Nginx lokal `/etc/nginx/sites-available/zenvora`: `listen 80; root /var/www/zenvora/backend/public; index index.php;` + `location / { try_files $uri $uri/ /index.php?$query_string; }` + `location ~ \.php$ { include snippets/fastcgi-php.conf; fastcgi_pass unix:/run/php/php8.3-fpm.sock; }` + `location ~ /\.(?!well-known) { deny all; }`. Aktifkan: `sudo ln -s /etc/nginx/sites-available/zenvora /etc/nginx/sites-enabled/ && sudo rm /etc/nginx/sites-enabled/default && sudo nginx -t && sudo systemctl reload nginx`. Simpan salinan ke `infra/nginx/app-zenvora.conf`.
- **Verifikasi**: dari S1: `curl -i http://<S2>/api/kesehatan` → 200 + `X-Served-By: server-2`.

### [ ] H8 ★ Deploy Laravel di S3
- **Perintah**: sama seperti H7 **kecuali**:
  - `.env`: salin `APP_KEY`, `JWT_SECRET`, `MIDTRANS_*` **persis** dari S2; `NAMA_SERVER=server-3`; `DB_READ_HOST=127.0.0.1` (replika lokal); `DB_WRITE_HOST=<S2>`.
  - **Jangan** jalankan `migrate` atau `db:seed` di S3.
- **Verifikasi**: dari S1: `curl -i http://<S3>/api/kesehatan` → `X-Served-By: server-3`, `db_baca_ok` dan `db_tulis_ok` true. Token JWT dari S2 diterima di S3: `curl -H "Authorization: Bearer <token-dari-S2>" http://<S3>/api/auth/saya` → 200.

### [ ] H9 ★ Penyimpanan bersama (NFS)
- **Perintah**:
  ```bash
  # S2
  sudo apt install -y nfs-kernel-server
  echo "/var/www/zenvora/backend/storage/app/public <S3>(rw,sync,no_subtree_check)" | sudo tee -a /etc/exports
  sudo exportfs -ra
  # S3
  sudo apt install -y nfs-common
  sudo mount <S2>:/var/www/zenvora/backend/storage/app/public /var/www/zenvora/backend/storage/app/public
  echo "<S2>:/var/www/zenvora/backend/storage/app/public /var/www/zenvora/backend/storage/app/public nfs defaults,_netdev 0 0" | sudo tee -a /etc/fstab
  ```
- **Verifikasi**: `df -h | grep nfs` di S3; unggah gambar produk lewat admin → gambar tampil baik saat dilayani S2 maupun S3.

### [ ] H10 ★ Nginx load balancer di S1
- **Perintah**:
  ```bash
  sudo apt install -y nginx
  ```
  `/etc/nginx/sites-available/zenvora-lb`:
  ```nginx
  upstream zenvora_app {
      server <S2>:80 max_fails=2 fail_timeout=10s;
      server <S3>:80 max_fails=2 fail_timeout=10s;
  }
  server {
      listen 80;
      server_name <domain>;
      client_max_body_size 5m;
      location / {
          proxy_pass http://zenvora_app;
          proxy_next_upstream error timeout http_502 http_503;
          proxy_connect_timeout 3s;
          proxy_set_header Host $host;
          proxy_set_header X-Real-IP $remote_addr;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_set_header X-Forwarded-Proto $scheme;
          add_header X-Upstream $upstream_addr always;
      }
  }
  ```
  ```bash
  sudo ln -s /etc/nginx/sites-available/zenvora-lb /etc/nginx/sites-enabled/
  sudo rm /etc/nginx/sites-enabled/default
  sudo nginx -t && sudo systemctl reload nginx
  ```
  Di `.env` S2 dan S3 isi `TRUSTED_PROXIES=<S1>`, lalu `php artisan config:cache`. Simpan konfigurasi ke `infra/nginx/s1-zenvora-lb.conf`.
- **Verifikasi**: `for i in 1 2 3 4 5 6; do curl -sI http://<domain>/api/kesehatan | grep -i x-served-by; done` → bergantian `server-2`, `server-3`.
- **Commit**: `chore(infra): konfigurasi Nginx round robin`

### [ ] H11 ★ HTTPS
- **Perintah**:
  ```bash
  sudo apt install -y certbot python3-certbot-nginx
  sudo certbot --nginx -d <domain> --redirect
  sudo certbot renew --dry-run
  ```
- **Verifikasi**: `curl -I https://<domain>/api/kesehatan` → 200, gembok valid di peramban; `http://` dialihkan ke `https://`.

### [ ] H12 ★ Cron dan queue
- **Perintah**:
  ```bash
  # S2 saja (hindari tugas terjadwal ganda)
  (crontab -l 2>/dev/null; echo "* * * * * cd /var/www/zenvora/backend && php artisan schedule:run >> /dev/null 2>&1") | crontab -
  ```
  Bila ada job antrean (mis. notifikasi FCM): buat service systemd `zenvora-queue.service` (`ExecStart=/usr/bin/php /var/www/zenvora/backend/artisan queue:work --sleep=3 --tries=3`, `User=www-data`, `Restart=always`) di S2 dan S3, lalu `sudo systemctl enable --now zenvora-queue`.
- **Verifikasi**: `crontab -l` di S2; `systemctl status zenvora-queue`.

### [ ] H13 ★ Arahkan Midtrans ke alamat proxy
- **Perintah**: dashboard sandbox → *Settings → Payment* → **Notification URL** = `https://<domain>/api/pembayaran/notifikasi`, *Finish/Unfinish/Error redirect URL* = `https://<domain>/pembayaran/selesai` (opsional).
- **Verifikasi**: bayar satu pesanan lewat simulator; halaman log notifikasi admin menampilkan baris baru dengan kolom server (bisa `server-2` atau `server-3`).

> **Tonggak 2 — VPS siap**: H1–H13 `[x]`.

---

## Fase R — Perbaikan fungsi (sebelum revisi tampilan)

> Asal kirim toko: **Kota Malang**. Zona dihitung server dari kota tujuan:
> **kota** = Malang Raya (Kota Malang, Kab. Malang, Kota Batu) · **jawa** = luar kota, masih di Pulau Jawa (Jatim, Jateng, DIY, Jabar, DKI, Banten) · **nusantara** = luar Pulau Jawa.
> Batas berat awal (boleh diubah di seeder): Kota 20 kg · Jawa 50 kg · Nusantara 30 kg.

### [x] R1 ★ Zona kirim ditentukan dari kota tujuan
- **Masalah**: aplikasi mengirim `kota_id`, tetapi `GET /api/kurir` mengabaikannya, jadi kurir pertama (Zenvora Kota) selalu terpilih dari kota mana pun. Checkout juga menerima kurir apa saja.
- **Perintah**:
  ```bash
  php artisan make:migration add_zona_to_kurir_table --no-interaction
  php artisan make:migration add_kota_tujuan_to_pesanan_table --no-interaction
  ```
  1. `config/wilayah.php`: daftar kota/kabupaten tujuan (`id`, `nama`, `provinsi`); zona dihitung dari provinsi dan Malang Raya, tidak ditulis manual per kota.
  2. Migrasi: `kurir.zona`, `kurir.max_berat_gram`; `pesanan.kota_tujuan`, `pesanan.zona_tujuan` (nullable untuk pesanan lama).
  3. `KurirSeeder`: Zenvora Kota "Malang Raya", Zenvora Jawa "Luar kota (Pulau Jawa)", Zenvora Nusantara "Luar Pulau Jawa".
  4. `GET /api/kurir?opsi=kota` menyertakan `zona`; `GET /api/kurir?kota_id=` hanya mengembalikan kurir zona itu.
  5. `CheckoutRequest`: `kota_id` wajib; kurir yang tidak melayani zona tujuan ditolak 422. Kota dan zona disimpan di pesanan.
  6. Mobile: memilih kota (bisa dicari) atau GPS → kurir dimuat ulang dan dipilih otomatis; label "RajaOngkir" dihapus; GPS mengenali "Kabupaten Malang" dan "Batu".
  7. Admin: rincian pesanan menampilkan kota dan zona tujuan.
  8. Hapus kode mati `ServisRajaOngkir::hitungTarif` dan variabel `RAJAONGKIR_*`.
- **Verifikasi**: Malang → hanya Zenvora Kota; Surabaya/Bandung → Zenvora Jawa; Medan/Denpasar → Zenvora Nusantara; checkout Medan dengan Zenvora Kota → 422.
- **Commit**: `feat: zona kurir ditentukan dari kota tujuan`

### [x] R2 ★ Batas berat per kurir
- **Perintah**:
  1. `ServisOngkir::hitung()`: total berat > `max_berat_gram` → `BentrokException` (409) "Total berat X kg melebihi batas Y kg untuk Zenvora …".
  2. `GET /api/kurir`: setiap kurir membawa `bisa_dipakai` dan `alasan`.
  3. Mobile: kurir yang tidak sanggup dinonaktifkan dengan alasannya; bila tidak ada yang sanggup, tampil "Kurangi jumlah barang".
- **Verifikasi**: keranjang 2 TV LG 50" (25 kg, stok seeder hanya 2) ke Malang → 409; ke Bandung → lolos. Batas: Kota 20 kg, Jawa 50 kg, Nusantara 30 kg.
- **Selesai**: `ff4040c` (backend, `tests/Feature/KurirZonaTest.php`), `615b59f` (mobile, `test/uji_wilayah_kurir_test.dart`).
- **Commit**: `feat: tolak checkout yang melebihi batas berat kurir`

### [x] R3 ★ Dokumen sesuai aturan ongkir
- **Perintah**: README bagian 2 (rumus tanpa `tarif_dasar`, zona, batas berat), `openapi.json` (kurir: `zona`, `max_berat_gram`, `bisa_dipakai`; checkout: `kota_id`).
- **Commit**: `docs: aturan zona dan batas berat ongkir`

### [ ] R4 ★ Gambar sesuai produk
- **Perintah**: tim menyiapkan 15 foto (png/jpg, maks 2 MB, satu per produk). Unggah lewat web admin produksi (otomatis tersedia di S3 lewat NFS). Untuk lokal: simpan di `backend/storage/app/public/products/` dan perbarui `gambar_path` di `ProdukSeeder`.
- **Verifikasi**: tidak ada produk berbagi gambar merek lain (LG/Dell/TCL ≠ apple.png, Acer ≠ lenovo.png).
- **Commit**: `chore: gambar khusus setiap produk`

### [x] R5 ★ Halaman utama diarahkan ke panel admin
- **Perintah**: `routes/web.php`: `/` → `redirect()->route('admin.dashboard')` (tamu otomatis ke halaman masuk). Hapus `welcome.blade.php`.
- **Verifikasi**: uji dosen "buka web tanpa login → dialihkan ke login" untuk `/` dan `/admin`.
- **Commit**: `fix(admin): halaman utama diarahkan ke panel admin`

### [x] R6 ◇ Update posisi paket (lacak ala Shopee)
- **Perintah**: form "Tambah update pengiriman" di rincian admin saat status `dikirim` → baris `riwayat_status_pesanan` (status tetap `dikirim`, `oleh` = admin, `catatan` = mis. "Paket tiba di hub Surabaya"). Linimasa mobile sudah menampilkan catatan.
- **Commit**: `feat: update posisi paket di linimasa`

### [x] R7 ◇ Pengerasan login admin
- **Perintah**: `.env` server: `SESSION_SECURE_COOKIE=true`, `ADMIN_EMAIL` bukan bawaan; middleware header keamanan (`X-Frame-Options: DENY`, `X-Content-Type-Options: nosniff`, `Referrer-Policy`); catat percobaan masuk gagal ke log.
- **Commit**: `feat(admin): pengerasan halaman masuk`

### [x] R8 ◇ Kebersihan sebelum dinilai
- **Perintah**: hapus `add_header X-Served-By` di Nginx S2/S3 (header ganda); perbarui atau hapus koleksi Postman lama; perbarui atau hapus tes bertanda `server`; hapus `image_picker` bila R9 tidak dikerjakan.
- **Commit**: `chore: rapikan sisa token statis dan header ganda`

### [x] R9 ◇ Foto bukti paket sampai
- **Perintah**: kolom `pesanan.foto_bukti_sampai`; admin mengunggah foto saat `dikirim`; API rincian `foto_bukti_url`; mobile menampilkan foto di atas tombol **Pesanan Diterima**.
- **Commit**: `feat: foto bukti paket sampai`

### [x] R10 ◇ Lupa kata sandi (versi admin)
- **Perintah**: menu admin "Pelanggan" dengan tombol reset kata sandi (kata sandi sementara tampil sekali); layar masuk mobile: tautan "Lupa kata sandi?" berisi petunjuk menghubungi admin. Versi email ditunda (server belum punya SMTP).
- **Commit**: `feat: reset kata sandi pembeli oleh admin`

> Setelah setiap blok: `php artisan test --compact`, `flutter test`, push, deploy S2 (`PERAN=primary`) lalu S3, build ulang APK bila mobile berubah. Revisi tampilan (termasuk animasi klik produk) dikerjakan **setelah** R1–R5.

---

## Fase U — Skenario uji dosen (wajib lolos)

| # | Skenario | Hasil yang diharapkan | Didukung oleh | Status |
|---|---|---|---|---|
| W1 | Buka web tanpa login | Dialihkan ke halaman masuk | `PastikanAdmin`, R5 untuk `/` | ☐ |
| W2 | Ubah stok produk di admin | Stok baru tampil di mobile | Admin produk + replikasi | ☐ |
| W3 | Buka daftar unit | Nomor seri tampil | Admin Unit & Serial | ☐ |
| W4 | Ubah status pesanan | Status berubah hanya ke tujuan yang sah | `StatusPesanan` | ☐ |
| W5 | Simpan nomor resi | Resi tersimpan, pesanan dikirim | Admin resi | ☐ |
| W6 | Buka log notifikasi | Notifikasi tampil | Log Pembayaran (E5) | ☐ |
| W7 | Buka dasbor | Ringkasan tampil | Dashboard admin | ☐ |
| N1 | 100 pengguna (nilai tambah) | Galat < 1% | K1 (k6) | ☐ |
| N2 | Katalog | p95 < 2 detik | K1 (k6) | ☐ |
| N3 | Satu server mati | Tetap melayani | I4 | ☐ |
| N4 | Tanpa JWT | Ditolak 401 | `AutentikasiJwt` (I6: lolos 21 Des) | ☐ |
| N5 | Notifikasi ganda | Diproses sekali | D9 lokal; ulangi di produksi lewat *Resend notification* | ☐ |

Setiap baris diuji di **server produksi**, tangkapan layarnya disimpan di `docs/uas/bukti/`, lalu dicatat di `docs/uas/hasil-uji.md` (I7).

---

## Fase I — Deploy aplikasi dan uji sistem terdistribusi

### [ ] I1 ★ Uji alur utuh lewat proxy
- **Perintah**: build debug ke alamat proxy `flutter run --dart-define=ALAMAT_SERVER=https://<domain>/api`, lalu: daftar → login → katalog → keranjang → checkout → bayar sandbox → admin `diproses` → `dikirim` + resi → pembeli tekan **Pesanan diterima** → `selesai`.
- **Verifikasi**: linimasa di mobile dan riwayat di admin menampilkan semua status dengan urutan benar.

### [ ] I2 ★ Bukti round robin
- **Perintah**:
  ```bash
  for i in $(seq 1 10); do curl -s -o /dev/null -D - https://<domain>/api/kesehatan | grep -i x-served-by; done
  sudo tail -f /var/log/nginx/access.log      # di S1, sambil membuka aplikasi
  ```
  Simpan tangkapan layar ke `docs/uas/bukti/round-robin.png`.

### [ ] I3 ★ Bukti replikasi
- **Perintah**: ubah stok produk di web admin, lalu:
  ```bash
  # S3
  sudo mysql -e "SELECT id, nama FROM zenvora.produk ORDER BY updated_at DESC LIMIT 3;"
  sudo mysql -e "SHOW REPLICA STATUS\G" | grep -E "Running|Behind"
  ```
  Simpan tangkapan layar ke `docs/uas/bukti/replikasi.png`.

### [ ] I4 ★ Uji kegagalan: matikan S3
- **Perintah**:
  ```bash
  # S3
  sudo systemctl stop nginx
  # laptop: jalankan loop I2 sambil memakai aplikasi → semua X-Served-By: server-2
  # S3
  sudo systemctl start nginx
  # laptop: loop I2 lagi → bergantian kembali
  ```
  Catat jumlah permintaan gagal saat transisi (target 0 karena `proxy_next_upstream`).

### [ ] I5 ★ Uji kegagalan: S2 mati dan replikasi terputus
- **Perintah**:
  1. S2: `sudo systemctl stop nginx` → katalog tetap tampil dari S3; checkout gagal dengan pesan jelas (primary tunggal menerima semua tulis — jelaskan saat demo). Nyalakan lagi.
  2. S3: `sudo mysql -e "STOP REPLICA;"` → ubah data di admin → data belum ada di S3 → `sudo mysql -e "START REPLICA;"` → data menyusul.

### [ ] I6 ★ Uji keamanan dasar
- **Perintah**:
  ```bash
  curl -i https://<domain>/api/pesanan                                   # 401
  curl -i -X POST https://<domain>/api/pembayaran/notifikasi \
    -H "Content-Type: application/json" \
    -d '{"order_id":"X","status_code":"200","gross_amount":"1000.00","transaction_status":"settlement","signature_key":"palsu"}'   # 403 + tercatat
  curl -m 5 http://<ip-publik-S2>                                         # gagal (firewall)
  curl -i https://<domain>/.env                                           # 403/404
  ```

### [ ] I7 ★ Catat hasil uji
- **Perintah**: tulis `docs/uas/hasil-uji.md` (tabel skenario, hasil, status, tangkapan layar dari I2–I6).
- **Commit**: `docs: hasil uji round robin, replikasi, dan kegagalan`

> **Tonggak 3 — deploy selesai**: I1–I7 `[x]`.

---

## Fase J — APK release

### [ ] J1 ★ Alamat proxy untuk release
- **Perintah**: hapus `android:usesCleartextTraffic="true"` dari `android/app/src/main/AndroidManifest.xml` (sudah HTTPS; tetap boleh di manifest `debug`); di workflow CI tambahkan `--dart-define=ALAMAT_SERVER=https://<domain>/api` pada langkah build APK.
- **Commit**: `chore(mobile): alamat proxy untuk build release`

### [ ] J2 ★ Penandatanganan release
- **Perintah**:
  ```bash
  keytool -genkey -v -keystore ~/zenvora-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias zenvora
  ```
  1. `android/key.properties` (storePassword, keyPassword, keyAlias, storeFile) → tambahkan ke `.gitignore`.
  2. `android/app/build.gradle.kts`: baca `key.properties` dan isi `signingConfigs.release`, pakai di `buildTypes.release`.
  3. ```bash
     flutter build apk --release --dart-define=ALAMAT_SERVER=https://<domain>/api
     ```
- **Verifikasi**: pasang `build/app/outputs/flutter-apk/app-release.apk` di HP fisik (data seluler, bukan Wi-Fi laptop) → alur I1 berhasil.
- **Commit**: `chore(mobile): konfigurasi penandatanganan APK release`

### [ ] J3 ★ Rilis GitHub
- **Perintah**:
  ```bash
  git tag v1.0.0 && git push origin v1.0.0
  gh release create v1.0.0 build/app/outputs/flutter-apk/app-release.apk --title "Zenvora v1.0.0" --notes "APK release UAS, terhubung ke https://<domain>/api"
  ```

---

## Fase K — Nilai tambah

### [ ] K1 ◇ Uji beban k6 (100 pengguna simultan)
- **Perintah**:
  1. Pasang k6 di laptop (`winget install k6` / `choco install k6`).
  2. Buat `infra/k6/beban-katalog.js`: `setup()` login sekali dengan akun uji dan bagikan token; `options = { vus: 100, duration: '5m', thresholds: { http_req_failed: ['rate<0.01'], 'http_req_duration{name:katalog}': ['p(95)<2000'] } }`; tiap iterasi `GET /produk` (tag `katalog`) + `GET /produk/{id}`, cek status 200 dan hitung header `X-Served-By`.
  3. ```bash
     k6 run infra/k6/beban-katalog.js -e ALAMAT=https://<domain>/api --summary-export=docs/uas/bukti/k6.json
     ```
  4. Hitung pembagian beban dari log Nginx S1: `sudo awk '{print $NF}' /var/log/nginx/access.log | sort | uniq -c` (aktifkan `$upstream_addr` di `log_format`).
- **Target**: galat < 1%, p95 katalog < 2 detik, beban S2:S3 ≈ 50:50. Tembakkan hanya ke server milik sendiri.
- **Commit**: `test(infra): skrip uji beban k6`

### [ ] K2 ◇ Docker
- **Perintah** (hanya bila semua ★ selesai): `backend/Dockerfile` (php:8.3-fpm + ekstensi + composer), `infra/docker/docker-compose.yml` untuk server aplikasi (app + nginx), jalankan di S2/S3 menggantikan instalasi langsung, MySQL tetap di host.
- **Commit**: `chore(infra): kontainerisasi backend`

---

## Fase L — Dokumentasi, slide, pengumpulan

### [ ] L1 ★ README UAS
- **Perintah**: tulis ulang `README.md`: ringkasan + aturan bisnis ongkir berat; arsitektur 3 server (diagram teks); cara menjalankan lokal (backend + mobile); cara deploy (rujuk `infra/`); **alamat server**: web admin `https://<domain>/admin`, Swagger `https://<domain>/api/documentation`, API `https://<domain>/api`; **akun uji** pembeli dan admin; tautan APK; **pernyataan pemakaian AI** (alat apa, untuk bagian apa, rujuk `docs/log-ai.md`); hapus bagian token statis UTS.
- **Commit**: `docs: README UAS`

### [ ] L2 ★ Log AI
- **Perintah**: lengkapi `docs/log-ai.md` untuk semua langkah UAS (tanggal, berkas/fitur, alat, apa yang dibantu, apa yang diperiksa sendiri).
- **Commit**: `docs: log pemakaian AI UAS`

### [ ] L3 ★ Slide (template resmi ITSK, 17 slide mengikuti susunan contoh)
- **Perintah**: isi per slide: (1) judul + anggota + peran, (2) gambaran umum + aturan ongkir berat, (3) peran pembeli/admin, (4) teknologi + versi (`php -v`, `flutter --version`, `mysql --version`, `nginx -v`), (5) kebutuhan fungsional mobile PB-01…, (6) web AD-01…, (7) nonfungsional NF-01…, (8) arsitektur 3 server + IP, (9) ERD (tambahkan `pembayaran`, `log_notifikasi_pembayaran`, `riwayat_status_pesanan`), (10) alur pembayaran Midtrans, (11) tangkapan layar mobile, (12) tangkapan layar web + log notifikasi ganda, (13) uji fungsional mobile, (14) uji fungsional web, (15) hasil k6, (16) pembagian tugas + jumlah commit (`git shortlog -sn --since=2026-12-01`), (17) tautan aset.
- Nama berkas: `UAS_Kelompok-03_<Domain>.pptx`.

### [ ] L4 ★ Latihan demo (≤ 45 menit)
- **Perintah**: gladi lengkap dengan stopwatch: slide 10 menit → demo mobile + web 15 menit (pembayaran sandbox langsung) → demo load balancer 10 menit (I2, I3, I4) → tanya jawab. Siapkan cadangan: video rekaman alur, terminal SSH S1–S3 sudah terbuka, akun uji sudah login di admin.

### [ ] L5 ★ Latihan tanya jawab
- **Perintah**: setiap anggota menjelaskan dengan kata sendiri: isi dan cara kerja JWT; kenapa token berlaku di S2 dan S3; verifikasi signature dan idempotensi webhook; round robin dan `proxy_next_upstream`; replikasi GTID dan jeda; kenapa session di DB; kenapa header `X-Served-By`; apa yang terjadi bila S2 atau S3 mati.

### [ ] L6 ★ Pengumpulan LMS (setiap anggota sendiri)
- **Perintah**: unggah `.pptx`, tautan repo GitHub, tautan web (`https://<domain>/admin`), tautan Swagger, berkas APK (tautan GitHub Release). **Paling lambat 23.59 sehari sebelum jadwal presentasi kelompok.**

> **Tonggak 4 — siap presentasi**: J dan L `[x]`.
