# Naskah Presentasi Zenvora (± 8 Menit)

> **Format:** presentasi sendiri, dokumentasi endpoint + demo aplikasi (mobile, web admin, Swagger).
> **Total:** 8 menit (7 menit bicara/demo + 1 menit tanya jawab).
> **Cara pakai:** bacalah bagian **Ucapkan** sebagai kalimat siap pakai; bagian **Lakukan** adalah aksi di layar; bagian *Catatan* tidak perlu diucapkan.

---

## 0. Checklist 30 Menit Sebelum Tampil (wajib)

| No | Aksi | Perintah / Lokasi | Bukti berhasil |
|:--:|---|---|---|
| 1 | Masuk folder backend | `cd C:\Users\ADMIN\Pbap-uts\backend` | prompt di folder backend |
| 2 | (Opsional) pulihkan data demo | `php artisan migrate:fresh --seed` | "Seeding: ... DONE" |
| 3 | Jalankan server | `php artisan serve --host=127.0.0.1 --port=8000` | "Server running on [http://127.0.0.1:8000]" |
| 4 | Cek API hidup | buka `http://127.0.0.1:8000/api/produk` di browser | JSON `"status":"sukses"` (browser tanpa token boleh karena route `/api/produk` memakai token; lihat catatan di bawah)* |
| 5 | Sambungkan MuMu | `adb connect 127.0.0.1:7555` | "connected to 127.0.0.1:7555" |
| 6 | Jalankan mobile | `cd ..\mobile` lalu `flutter run -d 127.0.0.1:7555` | katalog produk tampil |
| 7 | Siapkan Swagger | buka https://editor.swagger.io → **File → Import file** → `backend\public\openapi.json` | daftar "Zenvora API (15 Endpoint)" |
| 8 | Siapkan tab admin | buka `http://127.0.0.1:8000/admin/masuk` | form "Masuk Panel Penjual" |
| 9 | Pastikan flag demo mati | `backend\.env`: `ZENVORA_PAKSA_GALAT=false`, `ZENVORA_LAMBAT_DETIK=0` | tidak ada galat saat uji katalog |
| 10 | Tutup notifikasi & zoom browser 100% | Windows: `Win + A` → Focus assist | layar bersih |

\* Catatan: `GET /api/produk` tetap **wajib token** lewat header `Authorization`. Kalau browser tanpa header, hasilnya `401` — itu justru bahan demo "API bukan endpoint publik". Untuk cek cepat, pakai Swagger (langkah 7) dengan token pembeli.

**Angka demo yang dipakai (setelah `migrate:fresh --seed`):**

| Data | Nilai |
|---|---|
| Produk demo | Samsung Galaxy A55 5G 8/256 — stok 5, berat 213 g, garansi 12 bulan |
| Harga | Rp5.999.000 |
| Kurir | Zenvora Kota (Sidoarjo & Surabaya) — Rp4.000/kg |
| Berat tertagih | 213 g → dibulatkan ke atas = 1 kg |
| Ongkir | 1 × Rp4.000 = **Rp4.000** |
| Total | Rp5.999.000 + Rp4.000 = **Rp6.003.000** |
| Akun admin | `admin@zenvora.test` / `zenvora2026` |
| Token pembeli | `zenvora-dev-token-2026` |
| Token admin | `zenvora-dev-admin-token-2026` |

---

## 1. Pembuka (± 60 detik)

**Lakukan:** tampilkan slide/dokumen `README.md` atau halaman Swagger (belum di-Execute).

**Ucapkan:**

> "Selamat pagi/siang. Saya akan mempresentasikan **Zenvora**, aplikasi toko elektronik dan gawai. Produk ini terdiri dari tiga bagian yang saling terhubung: **API backend Laravel**, **aplikasi mobile Flutter untuk pembeli**, dan **web admin untuk penjual**.
>
> Fokus presentasi hari ini ada dua: **dokumentasi endpoint** yang menjadi kontrak resmi antarbagian, lalu **demo langsung** alur pembeli sampai pesanan diproses penjual.
>
> Kontrak kami berisi **15 endpoint API** ditambah **satu rute bantu gambar** di luar prefiks `/api`, sehingga hitungan kontrak tetap 15. Semua respons memakai pembungkus yang sama: `status`, `code`, `message`, dan `data`."

*Catatan: jangan buka dengan cerita teknis panjang — dosen ingin melihat bukti.*

---

## 2. Dokumentasi Endpoint (± 2 menit)

### 2.1 Buka kontrak

**Lakukan:** buka `docs/Perancangan/api-contract.md`, scroll ke daftar endpoint (Bagian 1).

**Ucapkan:**

> "Ini kontrak resmi kami. Ada 15 endpoint: katalog, keranjang, kurir, metode pembayaran, checkout, pesanan, dan mutasi produk.
>
> Perhatikan tiga hal. **Pertama**, ada dua token statis: token **pembeli** untuk alur belanja, dan token **admin** yang hanya berlaku untuk mutasi produk. **Kedua**, kode status dipakai konsisten: `401` token tidak dikenal, `403` token sah tapi tidak berhak, `404` data tidak ada, `409` bentrok stok atau transisi status, dan `422` validasi. **Ketiga**, checkout wajib mengirim header `X-Kunci-Idempoten` supaya klik ganda tidak membuat dua pesanan."

### 2.2 Tunjukkan Swagger (± 80 detik)

**Lakukan:** pindah ke editor.swagger.io yang sudah terimpor `backend\public\openapi.json`.

**Ucapkan:**

> "Kontrak tadi saya konversi menjadi spesifikasi **OpenAPI 3.0**. Panel kiri adalah file spesifikasinya dalam YAML; panel kanan adalah dokumentasi interaktif yang dirender dari file yang sama. Jadi dokumen dan alat uji tidak bisa berbeda — keduanya satu sumber."

**Ucapkan (sambil menunjuk panel kanan):**

> "Perhatikan susunan tiap endpoint. Ada **method dan path**, ringkasan fungsi, **parameter** yang boleh dikirim, **body** untuk POST/PUT, dan daftar **respons** yang mungkin: `200`, `401`, `403`, `404`, `409`, `422`. Setiap respons punya contoh bentuk aslinya. Artinya orang yang baru bergabung cukup membaca halaman ini untuk tahu cara memanggil API tanpa membuka kode."

**Lakukan:** klik **Authorize** → isi `zenvora-dev-token-2026` → Authorize → Close. Buka `GET /api/produk` → **Try it out** → isi `kategori = gadget`, `per_halaman = 10`, sisanya biarkan → **Execute**.

**Ucapkan:**

> "Saya coba baca katalog dengan token pembeli. Hasilnya `200` dengan pembungkus `status`, `code`, `message`, dan `data`. Di dalam `data` ada produk, varian, dan `gambar_url`. Perhatikan `message` dan `data` di sini berasal dari server sungguhan, bukan contoh statis."

**Ucapkan (opsional, tunjuk bagian Responses):**

> "Kalau saya buka tab respons `422`, terlihat bentuk galat validasi: ada `errors` per kolom. Ini yang dipakai aplikasi mobile untuk menaruh pesan di bawah kolom yang salah."

**Lakukan:** buka `POST /api/produk` → **Try it out** → **Execute** (token masih pembeli). Hasil harus **403**.

**Ucapkan:**

> "Sekarang saya coba tambah produk memakai token pembeli. Hasilnya `403` dengan pesan 'Mutasi produk hanya dapat dilakukan dengan token admin'. Ini **bukan bug** — ini pagar keamanan yang memang kami uji otomatis."

**Lakukan:** klik **Authorize** → ganti ke `zenvora-dev-admin-token-2026` → Authorize → Close → Execute lagi → **201**.

**Ucapkan:**

> "Dengan token admin, produk berhasil dibuat dengan kode `201`, artinya sumber daya baru terbentuk. Bandingkan dengan `GET` tadi yang memakai `200`. Satu token, dua hak akses berbeda — dan ini terbukti di depan Bapak/Ibu."

**Ucapkan (menutup bagian Swagger):**

> "Satu catatan pemakaian: Swagger hanya menyimpan **satu** token bearer pada satu waktu. Karena itu saat berpindah dari pembeli ke admin, saya membuka **Authorize** lagi dan mengganti nilainya. Ini bukan kekurangan API, hanya perilaku alat ujinya."

*Catatan: kalau waktu mepet, cukup lakukan `GET /api/produk` (200) dan `POST /api/produk` pembeli (403) — dua bukti ini sudah mewakili dokumentasi dan keamanan.*

### 2.3 Rute gambar

**Ucapkan:**

> "Satu detail yang sering terlewat: gambar produk tidak dikirim lewat API, tetapi sebagai URL di `/media/storage/...`. Respons produk berisi `gambar_url` yang menunjuk ke rute bantu itu. Rute ini sengaja di luar `/api`, sehingga jumlah endpoint kontrak tetap 15 dan bisa dicek dengan `php artisan route:list --path=api`."

*Catatan: kalau waktu mepet, lewati 2.3 dan langsung ke demo mobile.*

---

## 3. Demo Mobile (± 3 menit)

**Lakukan:** tampilkan emulator MuMu dengan aplikasi Zenvora di katalog.

### 3.1 Katalog

**Ucapkan:**

> "Saya mulai dari sisi pembeli. Katalog mengambil data dari `GET /api/produk` dengan paginasi dan filter kategori. Daftar ini juga memakai *lazy load*, jadi data berikutnya diambil saat discroll."

**Lakukan:** ketuk chip **Gadget** → tunjukkan hasil menyusut. Ketuk kolom cari → tulis `samsung` → hasil menyempit.

**Ucapkan:**

> "Filter dan pencarian diproses di server, bukan difilter di HP. Artinya aturan data hanya ada satu tempat."

### 3.2 Rincian produk + gambar dari server

**Lakukan:** ketuk **Samsung Galaxy A55 5G 8/256**.

**Ucapkan:**

> "Halaman ini menampilkan gambar yang tadi kita bahas, daftar varian, stok, berat, dan garansi. Perhatikan harga dan stok berasal dari server — aplikasi tidak menghitung sendiri. Produk dengan stok nol tetap tampil, tetapi ditandai habis dan tombol tambah dimatikan. Contohnya iPhone 15 dan TCL 32 inci di katalog."

### 3.3 Keranjang

**Lakukan:** ketuk **Tambah ke Keranjang** → buka ikon keranjang.

**Ucapkan:**

> "Keranjang tersimpan di server, bukan hanya di memori aplikasi. Subtotal di sini juga dihitung server sebesar **Rp5.999.000**. Kalau harga berubah di admin, subtotal ikut berubah saat keranjang dimuat ulang."

### 3.4 Checkout

**Lakukan:** ketuk **Lanjut ke Checkout** → pilih kurir **Zenvora Kota** → pilih **Transfer Manual** (atau **Bayar Tunai di Tempat**) → isi nama `Pembeli Demo`, alamat `Jl. Raya Sidoarjo No. 10, Sidoarjo` → perhatikan ringkasan → ketuk **Buat Pesanan**.

**Ucapkan:**

> "Di checkout, aplikasi **tidak** mengirim ongkir. Yang dikirim hanya `kurir_id` dan `metode_pembayaran_id`; server yang menghitung berat, pembulatan kilogram, ongkir, dan total. Berat 213 gram dibulatkan ke atas menjadi 1 kilogram, tarif Zenvora Kota Rp4.000 per kilogram, jadi totalnya **Rp6.003.000**.
>
> Aplikasi juga membuat kunci idempoten. Kalau tombol tertekan dua kali karena jaringan lambat, server mengembalikan pesanan yang sama, bukan membuat dua pesanan."

### 3.5 Setelah pesanan dibuat

**Lakukan:** tunggu pindah ke halaman rincian pesanan.

**Ucapkan:**

> "Pesanan berhasil dibuat dengan nomor `ZNV-...`. Status awalnya **menunggu pembayaran**. Di rincian ini juga terlihat **nomor seri unit fisik** yang dikunci untuk pesanan ini, plus rincian pembayaran dan alamat.

**Lakukan:** ketuk **Saya Sudah Bayar** → status berubah menjadi **Menunggu Konfirmasi**.

**Ucapkan:**

> "Pembeli hanya boleh mengubah status ke **menunggu konfirmasi** atau **dibatalkan**. Kalau aplikasi mencoba status lain, server menolak dengan `403`. Perpindahan status selebihnya adalah hak penjual."

*Catatan: kalau tombol ingin diklik dua kali untuk demo, keduanya tidak akan menggandakan pesanan karena status hanya boleh maju satu langkah.*

---

## 4. Demo Web Admin (± 90 detik)

**Lakukan:** pindah ke tab `http://127.0.0.1:8000/admin/masuk`, login `admin@zenvora.test` / `zenvora2026`.

**Ucapkan:**

> "Sekarang sisi penjual. Login admin memakai sesi web, bukan token API mobile. Dashboard menampilkan pesanan terbaru, pesanan aktif, dan produk yang stoknya menipis."

**Lakukan:** buka **Pesanan Masuk** → buka pesanan yang baru dibuat.

**Ucapkan:**

> "Pesanan dari mobile tadi langsung masuk ke sini. Saya verifikasi pembayaran, lalu proses, lalu kirim."

**Lakukan:** ketuk **Konfirmasi Pembayaran** (status menjadi `dibayar`) → ketuk tombol proses → saat muncul form resi, isi `JNE-123456789` → **Simpan Resi & Kirim**.

**Ucapkan:**

> "Status mengikuti alur yang sah: menunggu pembayaran, menunggu konfirmasi, dibayar, diproses, dikirim, selesai. Server menolak lompatan status dengan `409`. Nomor resi hanya bisa disimpan saat status akan menjadi **dikirim**."

**Lakukan:** buka menu **Produk** → tunjukkan daftar dan tombol **Ubah**/**Hapus**, lalu buka **Unit & Serial**.

**Ucapkan:**

> "Di sini penjual mengelola katalog, termasuk unggah gambar. Setiap unit fisik punya nomor seri sendiri, dan saat pesanan dibuat, unit tersebut otomatis berstatus terjual. Kalau pesanan dibatalkan, unit dikembalikan ke stok tersedia."

---

## 5. Demo Flag Galat (± 30 detik, opsional tapi berkesan)

**Ucapkan:**

> "Kami juga menyiapkan pemicu galat untuk membuktikan penanganan lima jenis galat di mobile. Cukup satu variabel lingkungan."

**Lakukan (galat 500):** buka `backend\.env`, ubah `ZENVORA_PAKSA_GALAT=true` → simpan → di emulator tarik-refresh katalog.

**Ucapkan:**

> "Server membalas `500` dengan pesan umum, tanpa jejak teknis. Aplikasi menampilkan layar galat server, bukan layar putih."

**Lakukan (timeout):** ubah `ZENVORA_PAKSA_GALAT=false` dan `ZENVORA_LAMBAT_DETIK=15` → tarik-refresh.

**Ucapkan:**

> "Server sengaja menahan 15 detik. Batas waktu aplikasi 10 detik, jadi muncul pesan batas waktu. Ini membuktikan aplikasi tidak menggantung selamanya. Setelah demo, flag saya kembalikan ke nol."

**Lakukan:** kembalikan `ZENVORA_LAMBAT_DETIK=0`, `ZENVORA_PAKSA_GALAT=false`. Kalau pernah menjalankan `php artisan config:cache`, jalankan `php artisan config:clear`.

---

## 6. Penutup (± 30 detik)

**Ucapkan:**

> "Kesimpulannya: kontrak 15 endpoint sudah terdokumentasi dan bisa diuji langsung lewat Swagger; aplikasi mobile dan web admin memakai kontrak yang sama; pembayaran, ongkir, stok, dan status dihitung server; dan keamanan token diuji otomatis.
>
> Kualitas saat ini: **39 tes backend lulus dengan 164 assertion**, pemeriksaan gaya kode bersih, dan analisis Dart bersih.
>
> Kami juga jujur menyebut satu keterbatasan: varian produk tampil dan bisa dipilih di UI, tetapi transaksi masih memakai harga produk induk, belum `varian_id`. Ini sudah tercatat sebagai GAP G1 di dokumentasi.
>
> Terima kasih, saya siap menerima pertanyaan."

---

## 7. Tanya Jawab — Jawaban Siap Pakai

| Pertanyaan dosen | Jawaban singkat |
|---|---|
| Kenapa ada dua token? | Token pembeli untuk alur belanja; token admin hanya untuk mutasi `/api/produk`. Dipisah agar aplikasi pembeli tidak bisa mengubah katalog walau tokennya bocor. |
| Apa itu idempoten? | Kunci unik per percobaan checkout. Permintaan dengan kunci sama mengembalikan pesanan yang sama, sehingga klik ganda tidak menggandakan pesanan. |
| Kenapa stok dicek ulang saat checkout? | Stok di keranjang bisa basi. Checkout mengunci baris produk (`lockForUpdate`) dan memeriksa unit tersedia; kalau kurang, balas `409` beserta item yang kurang. |
| Kenapa ongkir tidak dikirim dari aplikasi? | Supaya tidak bisa dimanipulasi. Aplikasi hanya mengirim kurir; server menghitung berat, pembulatan kg, tarif, dan total. |
| Bagaimana stok berkurang? | Satu unit fisik dengan nomor seri diikat ke baris detail pesanan; pembatalan mengembalikan unit ke status tersedia. |
| Apakah token produksi tetap statis? | Tidak. Ini keputusan pengembangan untuk demo; di produksi token harus per-pengguna dan bisa dicabut. |
| Kenapa gambar tidak lewat `/api`? | Agar jumlah endpoint kontrak tetap 15 dan gambar bisa diakses publik tanpa token; rutenya `/media/storage/{path}`. |
| Berapa lama pengerjaan? | Sebutkan sesuai kesepakatan tim (isi sendiri: ... minggu). |
| Apa yang belum selesai? | Varian belum transaksional (G1); token masih statis; belum ada pembayaran online otomatis. |

---

## 8. Rencana Cadangan (kalau demo gagal di depan)

| Gejala | Aksi cepat | Kalimat penutup |
|---|---|---|
| Emulator macet / app crash | Tutup app, jalankan ulang `flutter run -d 127.0.0.1:7555` | "Demo langsung terkendala emulator; saya tunjukkan bukti lewat pengujian otomatis dan Swagger." |
| Katalog kosong / `401` | Pastikan server hidup dan token di `mobile/lib/config/konfigurasi.dart` benar | "API aktif; mari saya buktikan lewat Swagger." |
| Checkout `409` stok kurang | Jalankan `php artisan migrate:fresh --seed` lalu ulangi | "Data demo telah diubah oleh uji sebelumnya; saya pulihkan dulu." |
| Admin menolak login | Pastikan `ADMIN_EMAIL`/`ADMIN_PASSWORD` tidak diubah di `.env` | "Kredensial demo ada di konfigurasi." |
| Swagger gagal impor | Buka `openapi.json` di notepad → copy → paste ke panel kiri editor | "Spesifikasi terbuka; saya tempel langsung." |
| Proyektor memotong layar | Kurangi zoom browser ke 90%, tutup sidebar | (tanpa komentar) |

**Bukti cadangan yang wajib sudah terbuka di tab lain:**
1. Swagger dengan respons `201` dan `403` yang sudah dieksekusi.
2. Terminal berisi hasil `php artisan test` (39 lulus).
3. Halaman admin daftar pesanan yang sudah berisi data.

---

## 9. Setelah Tampil

1. Matikan flag demo dan pastikan `.env` bersih.
2. Kembalikan data bila perlu: `php artisan migrate:fresh --seed`.
3. Hentikan server dan emulator.
4. Simpan tangkapan layar Swagger `201`/`403` sebagai bukti laporan bila diminta.
