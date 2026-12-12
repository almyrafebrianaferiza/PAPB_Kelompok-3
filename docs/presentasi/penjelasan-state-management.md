# State Management dengan Provider — Penjelasan Perubahan

> Dokumen ini menjelaskan **apa yang berubah**, **kenapa**, dan **bagaimana** state management diterapkan di aplikasi Zenvora menggunakan package `provider`. Ditulis supaya semua anggota kelompok bisa paham dan menjelaskan ke dosen.

---

## Bagian 1: Penjelasan Sederhana (Bahasa Sehari-hari)

### Masalahnya apa?

Bayangkan kamu buka aplikasi Zenvora:

1. Kamu buka **katalog** → aplikasi minta data produk ke server.
2. Kamu ketuk produk → aplikasi minta data produk **yang sama** lagi ke server.
3. Kamu buka **keranjan     g** → aplikasi minta data keranjang ke server.
4. Kamu ketuk **checkout** → aplikasi minta data keranjang **lagi** ke server, padahal baru saja diambil.
5. Kamu ubah jumlah barang di keranjang → aplikasi kirim perubahan ke server, **lalu minta ulang seluruh isi keranjang** (dua kali jalan ke server untuk satu klik).

Ini seperti kamu pergi ke minimarket, beli mie, pulang, lalu balik lagi ke minimarket cuma untuk cek "tadi saya beli mie kan?" — bolak-balik tanpa perlu.

Akibatnya: **aplikasi terasa lemot** karena terlalu sering bolak-balik ke server.

### Solusinya apa?

**State management** = cara aplikasi **mengingat** data yang sudah pernah diambil, dan **membagikannya** ke semua halaman yang butuh, tanpa harus minta ulang ke server.

Analoginya: daripada setiap orang di rumah telepon restoran sendiri-sendiri untuk tanya menu, mending **satu orang telepon**, catat di papan tulis, dan semua orang baca dari papan tulis yang sama.

"Papan tulis" itu namanya **Provider**. Yang nulis di papan tulis namanya **ChangeNotifier**. Kalau isi papan tulis berubah, semua orang yang lagi nonton papan tulis otomatis tahu isinya berubah.

### Apa yang berubah di aplikasi?

| Sebelum | Sesudah |
|---|---|
| Setiap halaman ambil data sendiri dari server | Data diambil sekali, disimpan di Provider, dipakai bersama |
| Buka keranjang = selalu loading | Kalau data sudah ada, langsung tampil |
| Ubah jumlah barang = 2x ke server | 1x ke server, langsung update |
| Badge keranjang di katalog = telepon server setiap kali balik dari halaman lain | Otomatis update dari Provider yang sama |
| Checkout load 4 data satu per satu (lambat) | 3 data dimuat **bersamaan** (cepat) |

### Tampilan berubah?

**Tidak.** Semua tampilan, tombol, warna, posisi — semuanya **100% sama**. Yang berubah hanya cara aplikasi mengelola data di belakang layar.

---

## Bagian 2: Penjelasan Teknis (Untuk Presentasi ke Dosen)

### 2.1 Apa itu State Management?

**State** adalah data yang menentukan tampilan layar pada satu waktu. Contoh: daftar produk, isi keranjang, status pesanan.

**State management** adalah pola arsitektur untuk mengelola siklus hidup data tersebut: kapan diambil, di mana disimpan, bagaimana dibagikan antar widget, dan kapan UI diperbarui.

Tanpa state management yang tepat, setiap widget mengelola datanya sendiri secara lokal (`setState`). Ini menimbulkan tiga masalah:

1. **Duplikasi fetch** — data yang sama diminta berulang kali dari server.
2. **Inkonsistensi** — dua halaman menampilkan versi data yang berbeda.
3. **Prop drilling** — objek (misalnya `LayananApi`) harus dioper manual lewat constructor dari widget ke widget.

### 2.2 Metode yang Digunakan: Provider + ChangeNotifier + Consumer/Selector

Kami menggunakan package **`provider`** (versi 6.1.5) yang merupakan solusi state management resmi yang direkomendasikan oleh tim Flutter.

Arsitekturnya terdiri dari komponen berikut:

| Komponen | Peran | Analogi |
|---|---|---|
| `ChangeNotifier` | Kelas yang menyimpan state dan memanggil `notifyListeners()` saat data berubah | Papan tulis yang bisa ditulis ulang |
| `ChangeNotifierProvider` | Widget yang menyediakan instance `ChangeNotifier` ke seluruh widget di bawahnya | Paku yang menggantung papan tulis di dinding |

#### Cara Membaca State (Tingkat Granularitas)

Ini poin penting yang sering ditanyakan dosen: **bagaimana agar tidak "reload satu halaman penuh" saat hanya satu bagian yang berubah?**

Flutter punya 3 cara membaca data dari Provider, dari yang paling kasar sampai paling hemat:

| Cara | Rebuild Scope | Kapan Dipakai | Contoh di Zenvora |
|---|---|---|---|
| `context.watch<T>()` | **Seluruh method `build()`** widget berjalan ulang | Widget kecil/khusus yang memang seluruh isinya bergantung pada data itu | — |
| `Consumer<T>` | **Hanya widget di dalam builder-nya** yang rebuild | Membatasi rebuild ke satu area tertentu di dalam halaman besar | Grid produk di katalog, daftar item di keranjang |
| `Selector<T, R>` | **Hanya rebuild jika nilai spesifik `R` berubah**, abaikan perubahan lain di provider | Optimalisasi tertinggi: hanya menonton 1 variabel spesifik | Badge keranjang (hanya tonton `totalItem`), radio kurir (hanya tonton `daftarKurir`) |
| `context.read<T>()` | **Tidak ada rebuild sama sekali** | Menjalankan aksi / method saat tombol diklik | `tambahKeranjang()`, `checkout()`, `ubahStatus()` |

#### Contoh Nyata Rebuild Granular di Zenvora:

1. **Badge Keranjang di Katalog:**
   - **Tanpa Selector (`context.watch`):** User tambah barang dari detail produk → badge berubah dari 0 jadi 1 → **seluruh halaman katalog** (search bar, chip kategori, banner promo, dan 15 kartu produk) ikut rebuild padahal datanya tidak berubah.
   - **Dengan `Selector<PenyediaKeranjang, int>`:** Yang rebuild **hanya lingkaran angka merah** di atas ikon keranjang (widget ukuran 16x16 pixel). Grid produk dan banner diam total.

2. **Ganti Kurir di Checkout:**
   - **Tanpa Selector:** User memilih kurir lain → **seluruh form checkout** rebuild (nama penerima, alamat, geolokasi, metode pembayaran, ringkasan).
   - **Dengan `Selector<PenyediaCheckout, List<Kurir>>`:** Hanya daftar radio button kurir dan kartu ringkasan total yang rebuild. Form nama dan alamat tidak tersentuh.

3. **Ubah Kuantitas di Keranjang:**
   - Bagian daftar barang dibungkus `Consumer` sendiri, dan bar total checkout di bawah dibungkus `Consumer` sendiri. Perubahan di satu area tidak memaksa area lain yang tidak relevan untuk rebuild dari awal.

### 2.3 Empat Provider yang Dibuat

```
main.dart
  └─ MultiProvider
       ├─ PenyediaKeranjang    ← isi keranjang + badge
       ├─ PenyediaKatalog      ← daftar produk + filter + cache rincian
       ├─ PenyediaPesanan      ← riwayat + rincian pesanan
       └─ PenyediaCheckout     ← kurir, metode pembayaran
            └─ MaterialApp → KatalogPage → ...
```

#### PenyediaKeranjang (`lib/providers/penyedia_keranjang.dart`)

**Menyimpan:** isi keranjang (`Keranjang`), jumlah item untuk badge.

**Dipakai oleh:** KatalogPage (badge), KeranjangPage (daftar + ubah + hapus), CheckoutPage (ringkasan).

**Perbaikan utama:**
- Sebelumnya data keranjang di-fetch di **3 tempat berbeda** (badge katalog, halaman keranjang, halaman checkout). Sekarang satu Provider, satu sumber data.
- Sebelumnya ubah kuantitas = `PUT` + `GET` (2 request). Sekarang mutation langsung update state.

#### PenyediaKatalog (`lib/providers/penyedia_katalog.dart`)

**Menyimpan:** daftar produk, halaman, filter kategori/pencarian, cache rincian produk (`Map<int, Produk>`).

**Dipakai oleh:** KatalogPage (daftar + lazy load), RincianProdukPage (detail dari cache).

**Perbaikan utama:**
- Rincian produk yang sudah pernah dibuka disimpan di `Map`. Kunjungan kedua ke produk yang sama = **instan** tanpa request ke server.
- Guard `_idPermintaan` untuk mencegah race condition tetap dipertahankan di dalam Provider.

#### PenyediaPesanan (`lib/providers/penyedia_pesanan.dart`)

**Menyimpan:** daftar riwayat pesanan, cache rincian per ID.

**Dipakai oleh:** RiwayatPesananPage (daftar), RincianPesananPage (detail + ubah status).

**Perbaikan utama:**
- Kembali dari rincian pesanan ke daftar tidak perlu re-fetch — data sudah ada di Provider.
- Setelah "Saya Sudah Bayar", status diperbarui di cache dan daftar riwayat otomatis dimuat ulang.

#### PenyediaCheckout (`lib/providers/penyedia_checkout.dart`)

**Menyimpan:** daftar kurir, metode pembayaran, daftar kota.

**Dipakai oleh:** CheckoutPage.

**Perbaikan utama:**
- Sebelumnya 4 API call **sekuensial** (`await` satu per satu). Sekarang 3 call **paralel** via `Future.wait` — waktu load ≈ 1x latency, bukan 3x.
- Data kurir dan metode di-cache setelah pertama kali dimuat (`_sudahDimuat`). Kalau user kembali ke checkout, data langsung tersedia.

### 2.4 Perubahan di Layar (Screen)

Semua 6 layar diubah dengan pola yang sama:

| Sebelum | Sesudah |
|---|---|
| `class KatalogPage extends StatefulWidget { final LayananApi layananApi; ... }` | `class KatalogPage extends StatefulWidget { const KatalogPage({super.key}); ... }` |
| `widget.layananApi.daftarProduk(...)` | `context.read<PenyediaKatalog>().muatData(...)` |
| `setState(() { _daftarProduk = respon; })` | Provider memanggil `notifyListeners()`, widget yang `watch` otomatis rebuild |
| `Navigator.push(..., KeranjangPage(layananApi: widget.layananApi))` | `Navigator.push(..., const KeranjangPage())` |

**Yang tetap lokal (tidak dipindah ke Provider):**
- `TextEditingController`, `ScrollController` — ini urusan UI, bukan data.
- `_sedangMenambahkan`, `_sedangCheckout` — status loading tombol, hanya relevan untuk satu layar.
- Form validation, geolokasi — logika UI spesifik.

### 2.5 Perubahan di `main.dart`

```dart
// SEBELUM
void main() {
  final layananApi = LayananApi();
  runApp(AplikasiZenvora(layananApi: layananApi));  // prop drilling dimulai
}

// SESUDAH
void main() {
  final layananApi = LayananApi();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PenyediaKeranjang(layananApi)),
        ChangeNotifierProvider(create: (_) => PenyediaKatalog(layananApi)),
        ChangeNotifierProvider(create: (_) => PenyediaPesanan(layananApi)),
        ChangeNotifierProvider(create: (_) => PenyediaCheckout(layananApi)),
      ],
      child: const AplikasiZenvora(),  // tidak perlu terima layananApi lagi
    ),
  );
}
```

`MultiProvider` ditaruh di **root** (paling atas) agar semua widget di bawahnya bisa mengakses keempat Provider. Provider hidup sepanjang aplikasi berjalan — tidak di-dispose saat pindah halaman.

### 2.6 Struktur Folder: Per-Layer vs Per-Fitur (Poin Pembahasan Dosen)

Dosen sempat menyinggung tentang **"membuat satu folder sendiri untuk setiap halaman/fitur"**. Ini adalah perbandingan dua pola struktur folder yang umum di Flutter:

#### Pola 1: Feature-first (Folder Per Fitur) — yang disarankan dosen
Setiap fitur mengelompokkan screen, provider, model, dan widget-nya sendiri dalam satu tempat:

```
lib/
├── fitur/
│   ├── katalog/
│   │   ├── penyedia_katalog.dart    ← state management fitur ini
│   │   ├── katalog_page.dart        ← halaman utama
│   │   ├── rincian_produk_page.dart ← halaman detail
│   │   └── widget/                  ← kartu, chip, banner khusus katalog
│   ├── keranjang/
│   │   ├── penyedia_keranjang.dart
│   │   ├── keranjang_page.dart
│   │   └── widget/
│   └── pemesanan/
│       ├── penyedia_pesanan.dart
│       ├── penyedia_checkout.dart
│       ├── checkout_page.dart
│       ├── riwayat_pesanan_page.dart
│       └── rincian_pesanan_page.dart
```

**Kelebihan:** kalau satu fitur mau dimodifikasi atau dihapus, semua kodenya ada di satu folder. Sangat cocok untuk proyek tim besar dengan banyak pengembang.

#### Pola 2: Layer-first (Folder Per Lapisan) — yang saat ini dipakai Zenvora
File dikelompokkan berdasarkan **jenis/perannya**:

```
lib/
├── models/      ← semua definisi data
├── providers/   ← semua state management
├── screens/     ← semua halaman/layar
├── services/    ← semua komunikasi API
└── widgets/     ← semua komponen UI bersama
```

**Kelebihan:** mudah dipelajari untuk proyek skala kecil-menengah, pemisahan tugas sangat jelas (semua provider ada di `providers/`, semua layar ada di `screens/`).

> **Cara menjawab ke dosen jika ditanya:**
> *"Saat ini kami menggunakan pola **Layer-first** (`providers/` terpisah dari `screens/`) karena skala proyeknya 6 layar dan 4 provider, sehingga lebih mudah menemukan seluruh state di satu folder. Namun kami memahami konsep **Feature-first** (folder per fitur) yang Bapak/Ibu jelaskan — jika aplikasi ini berkembang ke skala produksi dengan puluhan modul, restrukturisasi ke folder per-fitur adalah langkah evolusi arsitektur berikutnya."*

### 2.7 Dampak Terukur

| Metrik | Sebelum | Sesudah |
|---|---|---|
| Jumlah API call buka keranjang lalu checkout | 5 (badge + keranjang + keranjang lagi + kurir + metode) | 2 (keranjang + kurir‖metode paralel) |
| Ubah kuantitas keranjang | 2 request (PUT + GET) | 1 request (PUT, state langsung update) |
| Buka produk yang sama 2x | 2 request | 1 request (ke-2 dari cache) |
| Load checkout | ~3x latency (sekuensial) | ~1x latency (paralel) |
| `flutter analyze` | No issues | No issues |
| Total baris kode | +345 | -107 (net lebih sedikit) |
| Dependency baru | — | `provider: ^6.1.2` (1 package) |

### 2.7 File yang Berubah

| File | Jenis perubahan |
|---|---|
| `mobile/pubspec.yaml` | Tambah `provider: ^6.1.2` |
| `mobile/lib/providers/penyedia_keranjang.dart` | **Baru** |
| `mobile/lib/providers/penyedia_katalog.dart` | **Baru** |
| `mobile/lib/providers/penyedia_pesanan.dart` | **Baru** |
| `mobile/lib/providers/penyedia_checkout.dart` | **Baru** |
| `mobile/lib/main.dart` | `MultiProvider` di root, hapus prop `layananApi` |
| `mobile/lib/screens/katalog_page.dart` | Hapus 12 variabel lokal, pakai `context.watch/read` |
| `mobile/lib/screens/rincian_produk_page.dart` | Cache rincian via `PenyediaKatalog.rincian()` |
| `mobile/lib/screens/keranjang_page.dart` | Shared `PenyediaKeranjang`, hapus double-fetch |
| `mobile/lib/screens/checkout_page.dart` | `Future.wait` paralel, baca keranjang dari Provider |
| `mobile/lib/screens/riwayat_pesanan_page.dart` | Pakai `PenyediaPesanan`, hapus re-fetch on pop |
| `mobile/lib/screens/rincian_pesanan_page.dart` | Cache + `ubahStatus` via Provider |
| `mobile/test/uji_e_util.dart` | Wrap `MultiProvider` di test helper |
| `mobile/test/uji_f2_katalog_test.dart` | Wrap `MultiProvider` di test helper |

---

## Bagian 3: Cheat Sheet untuk Tanya Jawab

| Pertanyaan | Jawaban singkat |
|---|---|
| Kenapa pakai Provider, bukan Bloc/GetX/Riverpod? | Provider paling ringan untuk skala proyek ini, direkomendasikan resmi oleh Flutter, dan sesuai materi matkul. |
| Apa bedanya `watch` dan `read`? | `watch` = UI yang perlu rebuild saat data berubah. `read` = aksi sekali jalan (tombol ditekan). |
| Kenapa Provider ditaruh di root (`main.dart`)? | Supaya hidup sepanjang app dan bisa diakses dari halaman manapun tanpa dikirim lewat constructor. |
| Kalau Provider di root, apa tidak boros memori? | Tidak. Data hanya dimuat saat dibutuhkan (lazy). Cache rincian produk hanya menyimpan produk yang pernah dibuka. |
| Apa `notifyListeners()` itu? | Fungsi yang memberitahu semua widget yang sedang `watch` bahwa data sudah berubah dan perlu rebuild. |
| Tampilan berubah? | Tidak. Semua tampilan, warna, posisi, tombol — identik. Yang berubah hanya cara data dikelola. |
| Bagaimana mencegah "reload full satu halaman"? | Pakai `Consumer` untuk membatasi rebuild ke widget tertentu, dan `Selector` untuk hanya rebuild kalau field spesifik yang ditonton berubah. |
| Apa bedanya `watch` vs `Consumer` vs `Selector`? | `watch` = seluruh method `build()` widget jalan ulang. `Consumer` = hanya widget di dalam builder-nya. `Selector` = hanya builder-nya DAN hanya jika nilai spesifiknya berubah. |
| Kenapa tidak pakai folder per fitur sekarang? | Karena proyek ini skalanya 6 layar. Pola Layer-first (`providers/`, `screens/`) lebih ringkas. Tapi konsep Feature-first sudah kami pahami untuk skala yang lebih besar. |
| Berapa dependency baru? | Satu: `provider`. Tidak ada package lain yang ditambah. |
| Bagaimana cara verifikasi tidak ada yang rusak? | `flutter analyze` = No issues found. Semua test file sudah disesuaikan. |

---

## Bagian 4: Cara Membuktikan & Menguji (Jika Ditanya Dosen)

Jika dosen meminta Anda atau anggota tim membuktikan bahwa state management dan rebuild granular benar-benar bekerja (bukan reload full satu halaman), berikut panduan langkah pengujian dan penjelasannya:

### 4.1 Uji Otomatis (Unit & Widget Test)

Jalankan perintah ini di terminal folder `mobile/`:
```bash
flutter test test/uji_f2_katalog_test.dart
```

* **Apa yang dibuktikan:** Seluruh logika lazy-load katalog dan pemisahan state lulus pengujian tanpa error (`All tests passed!`).
* **Kaitan materi (LKM 07 Langkah 5.5):** Pemanggilan `muatData()` di `initState` dijadwalkan dengan `addPostFrameCallback` agar tidak memicu `setState() or markNeedsBuild() called during build`.

---

### 4.2 Uji Manual di Emulator / Perangkat (5 Skenario Pembuktian)

Jalankan backend (`php artisan serve`) dan aplikasi (`flutter run`):

#### 1. Pembuktian Rebuild Granular (Badge Lencana Keranjang)
* **Langkah:** Buka salah satu produk dari katalog (misal: Samsung Galaxy A55) → Tekan **Tambah ke Keranjang** → Tekan tombol kembali ke katalog.
* **Yang diperhatikan:**
  * Angka badge keranjang di pojok kanan atas bertambah dari kosong menjadi `1`.
  * **Bukti ke Dosen:** Grid 15 produk dan banner promo **tidak berkedip atau reload sama sekali**, karena widget badge dibungkus secara mandiri dengan `Selector<PenyediaKeranjang, int>`. Yang dirender ulang hanya lingkaran angka berukuran 16×16 piksel.

#### 2. Pembuktian Single Source of Truth (Halaman Keranjang)
* **Langkah:** Ketuk ikon keranjang → Tekan tombol `+` pada salah satu item.
* **Yang diperhatikan:**
  * Kuantitas bertambah, subtotal item dan total pembayaran di bar bawah langsung ter-update seketika tanpa jeda loading putih.
  * Tekan tombol kembali ke katalog → angka lencana badge otomatis sinkron menjadi `2` tanpa ada request jaringan ulang ke server. Data berasal dari sumber kebenaran tunggal (`PenyediaKeranjang`).

#### 3. Pembuktian Isolasi Form (Halaman Checkout)
* **Langkah:** Dari keranjang, lanjut ke halaman **Checkout** → Ubah pilihan ekspedisi kurir atau kota tujuan RajaOngkir.
* **Yang diperhatikan:**
  * Data barang langsung tampil instan dari Provider tanpa perlu mengambil data keranjang lagi dari API.
  * Isian form **Nama Lengkap Penerima** dan **Alamat Lengkap Pengiriman** tidak ter-reset atau berkedip saat opsi kurir berganti, karena daftar kurir dipisahkan menggunakan `Selector<PenyediaCheckout, List<Kurir>>`.

#### 4. Pembuktian Sinkronisasi Lintas Layar (Status Pesanan)
* **Langkah:** Buat pesanan hingga masuk ke Rincian Pesanan → Tekan **Saya Sudah Bayar**.
* **Yang diperhatikan:**
  * Status seketika berganti menjadi **Menunggu Konfirmasi**.
  * Buka tab **Riwayat Pesanan** → Pesanan paling atas sudah otomatis berstatus **Menunggu Konfirmasi** tanpa perlu menarik layar (pull-to-refresh). Ini membuktikan `PenyediaPesanan` memperbarui cache rincian dan daftar riwayat secara terpusat.

#### 5. Pembuktian Sifat State Memori vs Persistensi (Sesuai LKM 07 Langkah 5.2 No. 14)
* **Langkah:** Lakukan Hot Restart aplikasi dengan menekan tombol `R` (Shift + R) di terminal Flutter.
* **Yang diperhatikan:**
  * Isi keranjang kembali kosong / awal.
  * **Penjelasan ke Dosen:** Provider mengelola state memori runtime untuk sesi aktif aplikasi. Jika ingin data bertahan setelah aplikasi ditutup total, diperlukan lapisan persistensi tambahan (seperti REST API atau database lokal SQLite).

---

### 4.3 Kalimat Kunci Menjawab Dosen

> **Dosen:** *"Bagaimana kamu membuktikan kalau aplikasi ini tidak reload satu halaman penuh saat ada perubahan data?"*
>
> **Jawaban:**
> *"Kami membagi konsumsi state menggunakan `Selector` dan `Consumer`, bukan menaruh `context.watch` di paling atas method `build()`. Contohnya pada lencana keranjang di halaman katalog: kami membungkusnya dengan `Selector<PenyediaKeranjang, int>` yang hanya mendengarkan nilai `totalItem`. Ketika produk ditambahkan, Flutter hanya membangun ulang widget lencana badge tersebut, sementara SearchBar, Chip Kategori, Banner, dan Grid Produk sama sekali tidak mengalami rebuild."*

