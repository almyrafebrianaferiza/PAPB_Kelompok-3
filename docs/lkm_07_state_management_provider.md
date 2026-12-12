# Lembar Kerja Mahasiswa 07
## MEMAHAMI, MEMPRAKTIKKAN, EVALUASI & REFLEKSI
### State Management

## 1. Judul Pertemuan dan Topik
**Pertemuan 7 — Mengelola State Bersama dengan Provider dan ChangeNotifier**

| Keterangan | Isi |
| --- | --- |
| Mata kuliah | Pemrograman Aplikasi Perangkat Bergerak (PAPB) |
| Studi kasus | Keranjang pesanan pada aplikasi Kantin Informatika |
| Prasyarat | Proyek `kantin_informatika` hasil Pertemuan 6 berjalan; mahasiswa memahami class, getter, widget, `setState`, form, serta `Navigator.push`/`pop` |
| Alokasi tatap muka | $3 \times 50$ menit: pengantar dan persiapan 20 menit, praktikum 85 menit, evaluasi dan refleksi 45 menit |
| Tugas lanjutan | Satu challenge mandiri setelah praktikum; perkiraan 60–90 menit |
| Cara pakai | Bagian praktikum dibuka di laptop; evaluasi dan refleksi dikerjakan dengan tulisan tangan setelah laptop ditutup |
| Nama / NIM / Kelas | ................................................................................ |

Modul ini melanjutkan materi Pertemuan 4–6 di folder Materi PAPB. Penomoran 07 mengikuti materi terakhir yang tersedia, yaitu LKM 06. Pola Prediksi — Jalankan — Jelaskan, lima checkpoint, serta evaluasi dan refleksi dipertahankan, lalu digabung dalam satu dokumen sesuai urutan materi ini.

Pada Pertemuan 6, form mengembalikan jumlah porsi ke halaman rinci. Sekarang pesanan tersebut juga harus terlihat pada tab Keranjang dan lencana jumlah porsi. Inilah alasan data pesanan perlu memiliki pemilik yang dapat diakses bersama.

## 2. Tujuan Pembelajaran
Setelah menyelesaikan praktikum, mahasiswa mampu:
1. Mengelompokkan sedikitnya empat contoh state menjadi ephemeral state dan app state, disertai alasan berdasarkan siapa yang memerlukan data tersebut.
2. Menjelaskan Single Source of Truth melalui satu objek `KeranjangState` yang dipakai oleh halaman rinci, keranjang, dan lencana.
3. Memisahkan data, aturan perubahan pesanan, serta tampilan ke class yang berbeda.
4. Mengimplementasikan penambahan, pengurangan, penghapusan, dan pengosongan keranjang melalui `ChangeNotifier`.
5. Menempatkan `ChangeNotifierProvider` pada lingkup yang mencakup seluruh halaman pemakai, serta menggunakan `read`, `watch`, `Consumer`, dan `select` sesuai fungsinya.
6. Membuktikan sinkronisasi jumlah porsi dan total harga melalui skenario uji, termasuk pembatalan form, batas porsi, dan keadaan kosong.
7. Menjelaskan mengapa state yang tersedia lintas halaman belum tentu tersimpan setelah aplikasi dimulai ulang.

**Indikator akhir:** mahasiswa dapat menambah pesanan dari halaman rinci, mengubahnya dari tab Keranjang, dan melihat nilai yang konsisten ketika kembali ke halaman rinci tanpa menyimpan salinan jumlah pesanan di setiap halaman.

## 3. Alat dan Bahan (Software/Plugins)

### 3.1 Lingkungan praktikum

| Alat/bahan | Kegunaan dan pemeriksaan |
| --- | --- |
| Flutter SDK beserta Dart SDK | Gunakan lingkungan kelas yang sudah bekerja. LKM 06 mencantumkan Flutter 3.47, Dart 3.13, dan Android SDK API 36; cocokkan dengan hasil `flutter --version`, jangan menganggap angka tersebut sebagai syarat minimum library |
| VS Code dengan ekstensi Dart dan Flutter, atau Android Studio | Menulis kode, membaca diagnostic, dan menjalankan aplikasi |
| Emulator Android atau perangkat fisik | Menguji aplikasi; Chrome dapat dipakai jika target web tersedia pada proyek |
| Proyek `kantin_informatika` | Melanjutkan proyek sebelumnya, termasuk model menu, daftar, form, dan navigasi |
| Package `provider` versi `6.1.5+1` | Menyediakan objek state dan menghubungkan perubahan state dengan widget pemakai [R3] |
| `flutter_test` dari Flutter SDK | Menguji aturan keranjang tanpa membuka emulator |

`ChangeNotifier` merupakan bagian Flutter SDK. Tidak perlu memasang package tambahan bernama `change_notifier`.

### 3.2 Persiapan dan instalasi
Buat cadangan proyek atau commit kondisi Pertemuan 6 sebelum mengubah kode.

Buka terminal di folder proyek, lalu jalankan:
```bash
cd kantin_informatika
flutter --version
flutter doctor
flutter devices
flutter pub add provider:6.1.5+1
flutter pub get
```

Perintah `pub add` menambahkan dependency. Pastikan bagian yang relevan dalam `pubspec.yaml` memuat entri berikut, tanpa menghapus dependency lain:
```yaml
dependencies:
  flutter:
    sdk: flutter
  provider: 6.1.5+1
```

Versi dipatok agar seluruh kelas memakai versi package yang sama. Simpan `pubspec.lock` untuk mencatat versi dependency yang benar-benar terselesaikan. Jika resolusi versi gagal, periksa pesan batas versi SDK dan samakan lingkungan dengan asisten; jangan langsung menghapus batas versi proyek.

Jalankan versi Pertemuan 6 terlebih dahulu:
```bash
flutter run
```

Jika emulator belum tersedia dan proyek mendukung web:
```bash
flutter run -d chrome
```

Pastikan daftar menu dapat dicari, kartu membuka halaman rinci, form menerima jumlah 1–10, dan pembatalan form mengembalikan `null`.

Periksa berkas dasar berikut. Jika hilang, gunakan salinan proyek Pertemuan 6 dari asisten.

| Berkas lama | Kontrak yang dipakai dalam modul ini |
| --- | --- |
| `lib/menu.dart` | `Menu` memiliki constructor bernama `const` dan field `final`: `id: int`, `nama: String`, `harga: int`, `kategori: String`, `tersedia: bool`, serta `catatan: String?` |
| `lib/data_dummy.dart` | `muatMenuDummy()` / `muatMenuBanyak()` menghasilkan menu dengan ID unik |
| `lib/kartu_menu.dart` | `KartuMenu` menerima `Menu` dan callback `onTap` |
| `lib/halaman_menu.dart` | Membuka `HalamanRinciMenu(menu: hasil[indeks])` |
| `lib/form_pesanan.dart` | `FormPesanan(menu: ...)` mengembalikan jumlah porsi dengan `Navigator.pop<int>` setelah validasi dan `save()` |
| `lib/halaman_utama.dart` | Memiliki `_indeksTab`, `_isiTab`, dan `NavigationBar` dari Pertemuan 6 |
| `lib/halaman_tentang.dart` | Memiliki `HalamanTentang` untuk jalur `/tentang` |

**Catatan model:** pakai `Menu` versi Pertemuan 4–6 yang seluruh field-nya `final`, bukan contoh class awal Pertemuan 3 yang atributnya masih dapat diubah. Ini penting agar tampilan tidak mengubah data menu melalui referensi item keranjang.

**Batas studi kasus:** keranjang menyimpan menu dan jumlah porsi dalam memori untuk satu sesi. Nama pemesan pada form lama tetap menjadi latihan validasi, tetapi tidak ikut dikembalikan oleh kontrak `int` Pertemuan 6. Integrasi identitas pemesan, pembayaran, REST API, dan penyimpanan permanen berada di luar pertemuan ini.

## 4. Landasan Teori Singkat

### 4.1 State dan UI deklaratif
State adalah data yang diperlukan untuk menentukan tampilan pada suatu saat. Contohnya, jumlah porsi menentukan teks keranjang dan total harga. Dalam pendekatan deklaratif, kita menulis tampilan berdasarkan nilai state saat ini: $\text{UI} = \text{fungsi}(\text{state})$. Ketika data berubah, widget yang bergantung pada data tersebut perlu dibangun kembali. [R1]

Rebuild bukan memulai ulang aplikasi. Flutter menjalankan kembali `build()` pada bagian yang dijadwalkan, lalu memperbarui tampilan sesuai hasilnya. Rebuild juga tidak otomatis membuang objek `State` yang masih terpasang pada posisi dan identitas yang sesuai. `setState` menjadwalkan rebuild pada widget `State` pemiliknya; cakupannya dapat melibatkan subtree, sehingga lokasi pemanggilan tetap perlu diperhatikan. [R5]

### 4.2 Ephemeral state dan app state

| Aspek | Ephemeral state / state lokal | App state / state bersama |
| --- | --- | --- |
| Pemakai | Umumnya satu widget atau bagian UI kecil | Beberapa bagian aplikasi atau halaman |
| Contoh pada proyek | `_indeksTab`, kata kunci pencarian, penanda form sedang dibuka | Menu yang ada di keranjang dan jumlah porsinya |
| Pemilik pada praktikum | Objek `State` pada widget terkait | Satu objek `KeranjangState` |
| Cara mengubah | `setState`, controller, atau mekanisme lokal yang sesuai | Metode pada state bersama, lalu notifikasi kepada pendengar |
| Perlu permanen? | Bergantung kebutuhan | Juga bergantung kebutuhan; Provider tidak otomatis menyimpan ke disk |

Pembedaan ini didasarkan pada kebutuhan aplikasi, bukan hanya tipe variabel atau lamanya nilai disimpan. Sebagai contoh, pilihan tab dapat tetap lokal; pilihan tema yang dibutuhkan di seluruh aplikasi dapat dijadikan state bersama. [R2]

Provider tidak menggantikan semua `setState`. Pada aplikasi akhir, indeks tab dan penanda form masih memakai `setState`, sedangkan isi keranjang dikelola melalui `KeranjangState`.

### 4.3 Single Source of Truth dan pemisahan tanggung jawab
Single Source of Truth berarti ada satu sumber otoritatif untuk data tertentu. Untuk isi keranjang, sumber itu adalah `_items` pada satu instance `KeranjangState`.

| Lapisan | Class/berkas | Tanggung jawab |
| --- | --- | --- |
| Data | `Menu`, `ItemKeranjang` | Mewakili menu dan satu baris pesanan |
| Logika dan state | `KeranjangState` | Menjaga aturan porsi, mengubah isi, menghitung ringkasan, dan mengirim notifikasi |
| Penghubung | `ChangeNotifierProvider` | Menyediakan instance yang sama kepada widget di bawahnya |
| UI | Halaman rinci, halaman keranjang, lencana | Membaca state, mengirim tindakan pengguna, serta menampilkan hasil/pesan |

Total porsi dan total harga dihitung dari isi keranjang melalui getter. Keduanya tidak disimpan lagi sebagai variabel terpisah yang harus diperbarui manual. Dengan demikian, penghapusan item tidak dapat meninggalkan total lama hanya karena satu baris pembaruan terlupa.

### 4.4 Reaktivitas dengan ChangeNotifier dan Provider
`ChangeNotifier` menyediakan mekanisme pendengar; `notifyListeners()` memberi tahu pendengar setelah data berubah. `ChangeNotifierProvider` menghubungkan objek tersebut dengan widget yang bergantung padanya. [R1, R4]

| API | Fungsi | Penempatan pada contoh |
| --- | --- | --- |
| `context.read<T>()` | Mengakses objek tanpa berlangganan perubahan | Callback tombol dan fungsi penanganan aksi |
| `context.watch<T>()` | Berlangganan perubahan objek untuk membangun UI | `build()` halaman Keranjang |
| `Consumer<T>` | Menempatkan bagian UI yang mendengarkan state pada builder tersendiri | Teks jumlah porsi di halaman rinci |
| `context.select<T, R>()` | Berlangganan hasil pilihan tertentu dari objek | Lencana yang hanya memerlukan `totalPorsi` |

Pilih mekanisme sesuai kebutuhan widget. `read` bukan pilihan untuk menampilkan nilai yang harus mengikuti perubahan. `select` mengurangi pemicu rebuild akibat notifikasi state ketika hasil pilihan tidak berubah, tetapi tidak melarang rebuild karena alasan lain, misalnya perubahan parent. [R3, R7]

### 4.5 Lingkup state dan masa hidup
Tempatkan provider di atas pemakai bersama. Dalam praktikum ini, provider membungkus `AplikasiKantin`, sehingga berada di atas `MaterialApp` dan `Navigator`. Halaman yang dibuka dengan `push` maupun tab dapat membaca objek yang sama. Provider yang hanya membungkus isi tab Menu belum tentu tersedia bagi route baru yang dibangun oleh `Navigator` di atasnya. [R1]

Gunakan `create: (_) => KeranjangState()` untuk objek baru. Provider akan mengelola `dispose()` objek tersebut ketika provider dilepas. Constructor `.value` digunakan ketika menyediakan instance yang sudah ada; tidak diperlukan dalam implementasi ini. [R6]

Berpindah halaman tidak menghapus provider akar. Sebaliknya, hot restart atau menutup lalu menjalankan kembali aplikasi membuat state dalam memori kembali ke nilai awal. Penyimpanan permanen memerlukan mekanisme tambahan seperti database atau penyimpanan lokal.

## 5. Langkah Praktikum (Hands-on Lab)

**Cara kerja: Prediksi — Jalankan — Jelaskan**
Pada setiap modul, tuliskan prediksi sebelum menjalankan percobaan. Setelah itu catat hasil sebenarnya dan jelaskan perbedaannya. Tabel prediksi bukan tabel jawaban untuk disalin. Tunjukkan bukti pada asisten sebelum meminta paraf checkpoint.

| Modul | Fokus | Waktu |
| --- | --- | --- |
| M1 | Menentukan pemilik state | 10 menit |
| M2 | Model item dan aturan keranjang | 25 menit |
| M3 | Menyediakan state pada lingkup aplikasi | 10 menit |
| M4 | Menghubungkan UI dan navigasi | 25 menit |
| M5 | Menguji sinkronisasi dan menelusuri galat | 15 menit |
| **Total** | | **85 menit** |

Kode dengan keterangan *isi lengkap berkas* menggantikan isi berkas tersebut. Potongan yang disebut *ubah bagian berikut* ditempel pada lokasi yang disebutkan, bukan ditambahkan sebagai class kedua. Impor relatif mengasumsikan seluruh berkas aplikasi tetap berada langsung di dalam `lib/`, seperti proyek sebelumnya.

### Modul 1 — Menentukan pemilik state (10 menit)

#### Langkah 1.1 — Amati keterbatasan hasil Pertemuan 6.
Sebelum memodifikasi kode, jalankan versi lama. Buka satu menu, pesan 2 porsi, tutup halaman rinci, lalu buka kembali menu yang sama. Jika Anda sudah mengerjakan pengayaan keranjang sebelumnya, gunakan cadangan versi dasar untuk percobaan atau jelaskan bagaimana implementasi Anda menyimpan state.

| Percobaan pada versi dasar Pertemuan 6 | Prediksi saya | Hasil sebenarnya |
| --- | --- | --- |
| Pesan 2 porsi pada halaman rinci yang sedang terbuka | … | … |
| Tutup halaman rinci, kemudian buka ulang menu yang sama | … | … |
| Buka tab Keranjang yang masih berupa placeholder | … | … |

#### Langkah 1.2 — Tentukan pemilik data.

| Data | Siapa yang memerlukan? | Lokal / bersama? | Pemilik yang diusulkan |
| --- | --- | --- | --- |
| `_indeksTab` | … | … | … |
| Kata kunci pencarian | … | … | … |
| Jumlah setiap menu dalam keranjang | … | … | … |
| Total harga keranjang | … | … | … |

#### Langkah 1.3 — Jelaskan.
1. Mengapa `_porsiDipesan` pada halaman rinci lama tidak cukup untuk melayani tab Keranjang?
2. Apa risiko apabila tiap halaman memiliki `List` pesanan sendiri?
3. Mana yang harus menjadi data utama dan mana yang dapat dihitung dari data utama?

**Jawaban**
....................................................................................................................................
....................................................................................................................................

> **Checkpoint 1:** mahasiswa menunjukkan masalah pada versi lama dan dapat membedakan state lokal dengan data keranjang bersama.

### Modul 2 — Memisahkan model dan logika keranjang (25 menit)

#### Langkah 2.1 — Buat `lib/item_keranjang.dart` (isi lengkap berkas).
```dart
import 'menu.dart';

class ItemKeranjang {
  const ItemKeranjang({required this.menu, required this.jumlah});

  final Menu menu;
  final int jumlah;

  int get subtotal => menu.harga * jumlah;
}
```
Satu item berisi satu menu dan jumlah porsinya. Field `final` membuat objek ini tidak diubah setelah dibuat. Untuk mengubah jumlah, state akan membuat item pengganti. Harga menggunakan `int` dalam satuan rupiah, mengikuti model pertemuan sebelumnya.

#### Langkah 2.2 — Tetapkan aturan sebelum menulis state.
1. Setiap `menu.id` hanya memiliki satu baris keranjang; penambahan menu yang sama menambah jumlahnya.
2. Jumlah tersimpan per menu berada pada rentang 1–10. Ini batas total per menu, bukan hanya batas satu isian form.
3. Menu yang sedang habis tidak dapat ditambahkan.
4. Mengurangi satu porsi dari item berjumlah satu menghapus item tersebut.
5. Operasi yang ditolak tidak mengubah data dan tidak mengirim notifikasi perubahan.
6. UI tidak boleh mengubah koleksi langsung; seluruh perubahan melalui metode state.

#### Langkah 2.3 — Buat `lib/keranjang_state.dart` (isi lengkap berkas).
```dart
import 'package:flutter/foundation.dart';
import 'item_keranjang.dart';
import 'menu.dart';

class KeranjangState extends ChangeNotifier {
  static const int batasPorsiPerMenu = 10;

  final Map<int, ItemKeranjang> _items = {};

  List<ItemKeranjang> get items =>
      List<ItemKeranjang>.unmodifiable(_items.values);

  int get jumlahJenis => _items.length;

  int get totalPorsi =>
      _items.values.fold(0, (total, item) => total + item.jumlah);

  int get totalHarga =>
      _items.values.fold(0, (total, item) => total + item.subtotal);

  int jumlahUntuk(int menuId) => _items[menuId]?.jumlah ?? 0;

  // null berarti berhasil; String berisi alasan penolakan.
  String? tambah(Menu menu, {int jumlah = 1}) {
    if (!menu.tersedia) {
      return 'Menu sedang habis.';
    }
    if (jumlah < 1 || jumlah > batasPorsiPerMenu) {
      return 'Tambahan harus 1 sampai $batasPorsiPerMenu porsi.';
    }
    final lama = _items[menu.id];
    final jumlahBaru = (lama?.jumlah ?? 0) + jumlah;
    if (jumlahBaru > batasPorsiPerMenu) {
      return 'Maksimal $batasPorsiPerMenu porsi per menu di keranjang.';
    }
    _items[menu.id] = ItemKeranjang(
      menu: lama?.menu ?? menu,
      jumlah: jumlahBaru,
    );
    notifyListeners();
    return null;
  }

  void kurangi(int menuId) {
    final lama = _items[menuId];
    if (lama == null) return;
    if (lama.jumlah == 1) {
      _items.remove(menuId);
    } else {
      _items[menuId] = ItemKeranjang(
        menu: lama.menu,
        jumlah: lama.jumlah - 1,
      );
    }
    notifyListeners();
  }

  void hapus(int menuId) {
    if (_items.remove(menuId) != null) {
      notifyListeners();
    }
  }

  void kosongkan() {
    if (_items.isEmpty) return;
    _items.clear();
    notifyListeners();
  }
}
```
`String?` pada `tambah` adalah kontrak sederhana: `null` berarti berhasil, sedangkan teks berisi alasan penolakan. State menentukan apakah operasi sah; UI menentukan cara menampilkan pesan. State tidak menerima `BuildContext` dan tidak memanggil `Navigator` atau `ScaffoldMessenger`.

`items` mengembalikan snapshot daftar yang tidak dapat dimodifikasi. Ini melindungi struktur koleksi; keamanan objek di dalamnya juga bergantung pada `ItemKeranjang` dan `Menu` yang immutable sesuai kontrak proyek. Tidak cukup hanya memberi `final` pada sebuah `List` yang isinya tetap dapat diubah.

#### Langkah 2.4 — Prediksi hasil aturan.
Gunakan menu contoh Nasi Goreng Rp15.000 dan Es Teh Manis Rp5.000. Mulai dari keranjang kosong; tindakan pada tabel berurutan.

| Tindakan | Prediksi jenis / porsi / harga | Hasil setelah uji M5 |
| --- | --- | --- |
| Tambah Nasi Goreng 2 porsi | … | … |
| Tambah Nasi Goreng 1 porsi | … | … |
| Tambah Es Teh Manis 1 porsi | … | … |
| Kurangi Nasi Goreng 1 porsi | … | … |
| Hapus Es Teh Manis | … | … |

Jalankan pemeriksaan sintaks awal pada berkas yang baru dibuat:
```bash
flutter analyze lib/item_keranjang.dart lib/keranjang_state.dart
```

#### Langkah 2.5 — Jelaskan.
Mengapa kunci menggunakan ID, bukan nama menu? Mengapa total dihitung melalui getter? Mengapa validasi jumlah tetap diperlukan pada state walaupun form sudah memiliki validator?

**Jawaban**
....................................................................................................................................
....................................................................................................................................

> **Checkpoint 2:** kedua class terbentuk, pemeriksaan tidak menemukan error pada kedua berkas, dan mahasiswa dapat menelusuri aturan tambah/kurang tanpa mengandalkan widget.

### Modul 3 — Menyediakan satu state untuk seluruh pemakai (10 menit)

#### Langkah 3.1 — Sesuaikan `lib/main.dart`.
Berikut isi lengkap untuk proyek dasar Pertemuan 6. Jika proyek memiliki tema atau jalur tambahan dari pengayaan, pertahankan konfigurasi tersebut sambil menerapkan pembungkus provider yang sama.

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'halaman_tentang.dart';
import 'halaman_utama.dart';
import 'keranjang_state.dart';

void main() {
  runApp(
    ChangeNotifierProvider<KeranjangState>(
      create: (_) => KeranjangState(),
      child: const AplikasiKantin(),
    ),
  );
}

class AplikasiKantin extends StatelessWidget {
  const AplikasiKantin({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kantin Informatika',
      initialRoute: '/',
      routes: {
        '/': (context) => const HalamanUtama(),
        '/tentang': (context) => const HalamanTentang(),
      },
    );
  }
}
```
Jangan membuat `KeranjangState()` baru di halaman rinci dan halaman keranjang. `create` di atas menyediakan satu instance untuk subtree aplikasi ini; pembuatan melalui Provider secara bawaan dapat bersifat lazy sampai pertama kali diperlukan. Jangan menambahkan `home` bersamaan dengan jalur `'/'` pada konfigurasi ini.

#### Langkah 3.2 — Prediksi, jalankan, dan jelaskan.

| Pertanyaan | Prediksi saya | Hasil pemeriksaan |
| --- | --- | --- |
| Apakah route yang dibuka Navigator dapat menjangkau provider di atas MaterialApp? | … | … |
| Apa akibat membuat satu provider baru lagi khusus di tab Keranjang? | … | … |
| Apakah mengganti tab menghapus provider akar? | … | … |

Lakukan hot restart setelah menambah provider akar. Untuk aplikasi yang sedang berjalan melalui terminal `flutter run`, gunakan tombol `R` (huruf kapital). Ini berbeda dari `r` untuk hot reload. Aplikasi pada tahap ini masih memakai sebagian tampilan lama; UI reaktif disambungkan pada M4.

> **Checkpoint 3:** aplikasi tetap dapat dijalankan dan mahasiswa dapat menunjukkan bahwa provider berada di atas `MaterialApp`, bukan hanya di dalam tab Menu.

### Modul 4 — Menghubungkan form, keranjang, dan lencana (25 menit)

#### Langkah 4.1 — Pastikan kontrak form tetap mengembalikan `int`.
Pada `FormPesanan`, bagian `_simpan()` harus memiliki urutan berikut. Pertahankan kedua field, validator, `onSaved`, dan mekanisme penjagaan isian dari pertemuan sebelumnya.

```dart
void _simpan() {
  if (_kunciForm.currentState!.validate()) {
    _kunciForm.currentState!.save();
    Navigator.of(context).pop<int>(_jumlahPorsi);
  }
}
```
Gunakan tipe `PopScope<int>` jika form Anda memakai `PopScope`, agar sesuai dengan route yang mengembalikan `int`. Form hanya mengembalikan hasil; jangan sekaligus memanggil `tambah` pada form dan halaman rinci, karena satu submit akan masuk dua kali.

#### Langkah 4.2 — Ganti `lib/halaman_rinci_menu.dart` (isi lengkap berkas).
```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'form_pesanan.dart';
import 'keranjang_state.dart';
import 'menu.dart';

class HalamanRinciMenu extends StatefulWidget {
  const HalamanRinciMenu({super.key, required this.menu});

  final Menu menu;

  @override
  State<HalamanRinciMenu> createState() => _HalamanRinciMenuState();
}

class _HalamanRinciMenuState extends State<HalamanRinciMenu> {
  bool _sedangMembukaForm = false;

  Future<void> _bukaForm() async {
    if (_sedangMembukaForm) return;
    setState(() => _sedangMembukaForm = true);
    try {
      final hasil = await Navigator.of(context).push<int>(
        MaterialPageRoute<int>(
          builder: (context) => FormPesanan(menu: widget.menu),
        ),
      );
      if (!mounted || hasil == null) return;
      final pesanGalat = context.read<KeranjangState>().tambah(
        widget.menu,
        jumlah: hasil,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            pesanGalat ?? '$hasil porsi ditambahkan ke keranjang.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _sedangMembukaForm = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final menu = widget.menu;
    return Scaffold(
      appBar: AppBar(title: Text(menu.nama)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Kategori: ${menu.kategori}'),
          Text('Harga: Rp${menu.harga}'),
          Text(menu.catatan ?? 'Tanpa catatan'),
          Text(menu.tersedia ? 'Tersedia' : 'Sedang habis'),
          const SizedBox(height: 16),
          Consumer<KeranjangState>(
            builder: (context, keranjang, child) {
              final jumlah = keranjang.jumlahUntuk(menu.id);
              return Text('Di keranjang: $jumlah porsi');
            },
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: menu.tersedia && !_sedangMembukaForm
                ? _bukaForm
                : null,
            child: const Text('Tambah melalui form'),
          ),
        ],
      ),
    );
  }
}
```
Hapus `_porsiDipesan` dan logika penambahannya yang lama. Jumlah yang ditampilkan sekarang berasal dari keranjang. `_sedangMembukaForm` tetap lokal karena hanya mengatur apakah tombol pada halaman ini sedang boleh membuka form lagi.

`setState` di sini mengelola kesiapan tombol. Perubahan pesanan sendiri dilakukan oleh `KeranjangState.tambah()` dan diumumkan melalui `notifyListeners()`.

#### Langkah 4.3 — Buat `lib/halaman_keranjang.dart` (isi lengkap berkas).
```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'keranjang_state.dart';

class HalamanKeranjang extends StatelessWidget {
  const HalamanKeranjang({super.key});

  @override
  Widget build(BuildContext context) {
    final keranjang = context.watch<KeranjangState>();
    final items = keranjang.items;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Keranjang'),
        actions: [
          IconButton(
            tooltip: 'Kosongkan keranjang',
            onPressed: items.isEmpty
                ? null
                : () => context.read<KeranjangState>().kosongkan(),
            icon: const Icon(Icons.delete_sweep),
          ),
        ],
      ),
      body: items.isEmpty
          ? const Center(child: Text('Keranjang masih kosong'))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (context, index) => const Divider(),
              itemBuilder: (context, index) {
                final item = items[index];
                return Column(
                  key: ValueKey(item.menu.id),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.menu.nama,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text('${item.jumlah} porsi × Rp${item.menu.harga}'),
                    Text('Subtotal: Rp${item.subtotal}'),
                    Wrap(
                      spacing: 8,
                      children: [
                        IconButton(
                          tooltip: 'Kurangi ${item.menu.nama}',
                          onPressed: () => context
                              .read<KeranjangState>()
                              .kurangi(item.menu.id),
                          icon: const Icon(Icons.remove),
                        ),
                        IconButton(
                          tooltip: 'Tambah ${item.menu.nama}',
                          onPressed: () {
                            final galat = context
                                .read<KeranjangState>()
                                .tambah(item.menu);
                            if (galat != null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(galat)),
                              );
                            }
                          },
                          icon: const Icon(Icons.add),
                        ),
                        TextButton(
                          onPressed: () => context
                              .read<KeranjangState>()
                              .hapus(item.menu.id),
                          child: const Text('Hapus menu'),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            '${keranjang.jumlahJenis} jenis • '
            '${keranjang.totalPorsi} porsi\n'
            'Total: Rp${keranjang.totalHarga}',
          ),
        ),
      ),
    );
  }
}
```
Halaman ini dapat berupa `StatelessWidget` karena tidak memiliki objek `State` lokal. Ia tetap bisa rebuild saat dependency Provider berubah. `StatelessWidget` tidak berarti layar harus selalu statis.

#### Langkah 4.4 — Buat `lib/lencana_keranjang.dart` (isi lengkap berkas).
```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'keranjang_state.dart';

class LencanaKeranjang extends StatelessWidget {
  const LencanaKeranjang({super.key});

  @override
  Widget build(BuildContext context) {
    final total = context.select<KeranjangState, int>(
      (state) => state.totalPorsi,
    );
    return Badge.count(
      count: total,
      isLabelVisible: total > 0,
      child: const Icon(Icons.shopping_cart),
    );
  }
}
```
Lencana menampilkan jumlah porsi, bukan jumlah jenis menu. Dua porsi Nasi Goreng dan satu porsi Es Teh berarti angka 3, meskipun hanya dua baris menu. Gunakan `Badge.count` sebagai pembungkus ikon; jangan menambahkan parameter `badge` pada `NavigationDestination`. [R8]

#### Langkah 4.5 — Ubah empat bagian pada `lib/halaman_utama.dart`.
Tambahkan dua impor:
```dart
import 'halaman_keranjang.dart';
import 'lencana_keranjang.dart';
```

Ganti `_isiTab` yang lama:
```dart
static const List<Widget> _isiTab = [
  HalamanMenu(),
  HalamanKeranjang(),
  Center(child: Text('Halaman akun')),
];
```

Ganti `body: _isiTab[_indeksTab]` dengan:
```dart
body: IndexedStack(
  index: _indeksTab,
  children: _isiTab,
),
```

Ganti hanya tujuan Keranjang pada `NavigationBar.destinations`:
```dart
NavigationDestination(
  icon: LencanaKeranjang(),
  label: 'Keranjang',
),
```

Pertahankan `_indeksTab`, `onDestinationSelected` dengan `setState`, tab lain, serta konfigurasi laci yang sudah ada. Jika Anda sebelumnya memasang `selectedIcon` keranjang secara khusus, gunakan `LencanaKeranjang()` juga agar angka tidak hilang ketika tab dipilih. Potongan di atas boleh berada di daftar `destinations: const [...]` karena constructor lencana bersifat `const`.

`IndexedStack` mempertahankan child tab agar kata kunci pencarian dan state lokal tab tidak dibuang hanya karena beralih tab. Ia bukan penyimpan keranjang: keranjang tetap dimiliki provider. Pendekatan ini cocok untuk tiga tab ringan; child tetap terpasang dan memakai sumber daya meskipun tidak terlihat. [R9]

#### Langkah 4.6 — Prediksi dan jalankan.
Lakukan hot restart, kemudian isi tabel:

| Percobaan | Prediksi saya | Hasil sebenarnya |
| --- | --- | --- |
| Pesan 2 porsi, lalu lihat tab Keranjang dan lencananya | … | … |
| Tambahkan menu yang sama dari form sekali lagi | … | … |
| Kurangi jumlah dari tab Keranjang, lalu buka kembali rinci menu | … | … |
| Buka form lalu batalkan tanpa menyimpan | … | … |
| Ketik pencarian, pindah tab, lalu kembali ke Menu | … | … |

#### Langkah 4.7 — Jelaskan.
1. Mengapa form masih boleh memakai `Navigator.pop<int>` walaupun aplikasi sudah memakai Provider?
2. Mengapa jumlah pada halaman rinci tidak lagi hilang ketika halaman tersebut ditutup dan dibuka kembali?
3. Mengapa mempertahankan tab dengan `IndexedStack` berbeda dari menyediakan state bersama?

**Jawaban**
....................................................................................................................................
....................................................................................................................................

> **Checkpoint 4:** penambahan dari form masuk sekali, halaman keranjang menampilkan isi yang benar, dan lencana mengikuti total porsi.

### Modul 5 — Membuktikan sinkronisasi dan menelusuri galat (15 menit)

#### Langkah 5.1 — Rapikan dan periksa kode.
```bash
dart format lib
flutter analyze
```
Periksa juga `test/widget_test.dart` bawaan proyek. Bila masih menguji aplikasi counter atau class `MyApp` lama, sesuaikan uji tersebut dengan aplikasi Kantin, atau hapus hanya uji template counter yang sudah tidak relevan. Jangan menghapus uji proyek lainnya hanya untuk memperoleh hasil bersih.

#### Langkah 5.2 — Jalankan uji manual berikut.
Untuk `muatMenuBanyak()` Pertemuan 5, gunakan Nasi Goreng 1 (ID 1), Es Teh Manis 1 (ID 2), dan Soto Ayam 1 (ID 3). Jika menggunakan tiga menu asli, namanya sama tanpa akhiran 1. Harga masing-masing Rp15.000, Rp5.000, dan Rp17.000; Soto Ayam berstatus habis.

Tindakan pada tabel berurutan. Catat bukti hasil yang Anda dapatkan, bukan hanya memberi tanda centang.

| No. | Tindakan | Hasil yang harus terjadi | Hasil / bukti mahasiswa |
| --- | --- | --- | --- |
| 1 | Kosongkan keranjang | 0 jenis, 0 porsi, total Rp0; pesan kosong muncul; label angka lencana tersembunyi | … |
| 2 | Tambah Nasi Goreng 2 porsi melalui form | 1 jenis, 2 porsi, total Rp30.000 | … |
| 3 | Tambah Nasi Goreng lagi 1 porsi | Tetap 1 jenis; 3 porsi; total Rp45.000 | … |
| 4 | Tambah Es Teh Manis 1 porsi | 2 jenis, 4 porsi, total Rp50.000; lencana 4 | … |
| 5 | Kurangi Nasi Goreng satu kali | 2 jenis, 3 porsi, total Rp35.000 | … |
| 6 | Hapus Es Teh Manis | 1 jenis, 2 porsi, total Rp30.000 | … |
| 7 | Kembali ke rinci Nasi Goreng | Teks menunjukkan 2 porsi, sesuai keranjang | … |
| 8 | Buka form, isi jumlah, lalu batalkan keluar tanpa menyimpan | Isi dan total keranjang tidak berubah | … |
| 9 | Tambah 8 porsi Nasi Goreng dari form | 10 porsi Nasi Goreng; total Rp150.000 | … |
| 10 | Tekan tombol tambah sekali di keranjang | Pesan batas porsi muncul; tetap 10 porsi dan Rp150.000 | … |
| 11 | Buka rinci Soto Ayam | Tombol tambah nonaktif karena menu habis | … |
| 12 | Kosongkan, tambah 1 Es Teh, lalu tekan kurang | Item terakhir terhapus; kembali 0 porsi dan Rp0 | … |
| 13 | Tambah 1 Es Teh, pindah tab, lalu kembali | Isi keranjang tetap 1 porsi | … |
| 14 | Lakukan hot restart | Keranjang kosong kembali karena belum ada persistensi | … |

Penulisan angka pada kode mengikuti materi lama, misalnya `Rp50000` tanpa pemisah ribuan. Nilainya sama dengan Rp50.000 pada tabel.

#### Langkah 5.3 — Percobaan terkontrol: data berubah tanpa notifikasi.
1. Isi keranjang dengan satu porsi menu, lalu buka tab Keranjang.
2. Prediksi akibat menghilangkan `notifyListeners()` pada metode `tambah` saja.
3. Komentari sementara pemanggilan tersebut, lakukan hot reload, kemudian tekan tombol `+` di tab Keranjang.
4. Amati jumlah, subtotal, dan lencana. Jangan berpindah tab, mengetik kode lagi, atau memicu rebuild lain selama pengamatan.
5. Pulihkan baris `notifyListeners()` dan lakukan hot restart sebelum uji berikutnya.

| Prediksi | Hasil pengamatan | Penjelasan: data vs UI |
| --- | --- | --- |
| … | … | … |

Lakukan percobaan dari tombol `+` pada keranjang karena callback itu tidak memanggil `setState`. Aksi lain yang kebetulan memicu rebuild dapat menutupi masalah notifikasi yang hilang. Ini menjelaskan mengapa tampilan yang sesekali benar belum membuktikan mekanisme reaktivitas sudah benar.

#### Langkah 5.4 — Uji aturan dengan `flutter_test`.
Buat `test/keranjang_state_test.dart` dengan isi berikut. Uji ini memeriksa hasil operasi dan perlindungan data; ia tidak memerlukan emulator. Impor `package:kantin_informatika/...` mengikuti nilai `name` proyek pada `pubspec.yaml`; sesuaikan bila nama paket proyek Anda berbeda.

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:kantin_informatika/keranjang_state.dart';
import 'package:kantin_informatika/menu.dart';

void main() {
  const nasi = Menu(
    id: 1,
    nama: 'Nasi Goreng',
    harga: 15000,
    kategori: 'makanan',
    tersedia: true,
  );
  const teh = Menu(
    id: 2,
    nama: 'Es Teh Manis',
    harga: 5000,
    kategori: 'minuman',
    tersedia: true,
  );
  const sotoHabis = Menu(
    id: 3,
    nama: 'Soto Ayam',
    harga: 17000,
    kategori: 'makanan',
    tersedia: false,
  );

  late KeranjangState state;

  setUp(() => state = KeranjangState());
  tearDown(() => state.dispose());

  test('menu yang sama digabung dan total selalu mengikuti isi', () {
    expect(state.tambah(nasi, jumlah: 2), isNull);
    expect(state.tambah(nasi), isNull);
    expect(state.tambah(teh), isNull);
    expect(state.jumlahJenis, 2);
    expect(state.jumlahUntuk(1), 3);
    expect(state.totalPorsi, 4);
    expect(state.totalHarga, 50000);
  });

  test('masukan tidak sah tidak mengubah data atau mengirim notifikasi', () {
    var notifikasi = 0;
    state.addListener(() => notifikasi++);

    expect(state.tambah(nasi, jumlah: 0), isNotNull);
    expect(state.tambah(nasi, jumlah: -1), isNotNull);
    expect(state.tambah(nasi, jumlah: 11), isNotNull);
    expect(state.tambah(sotoHabis), isNotNull);
    expect(state.items, isEmpty);
    expect(notifikasi, 0);

    expect(state.tambah(nasi, jumlah: 10), isNull);
    expect(state.tambah(nasi), isNotNull);
    expect(state.jumlahUntuk(1), 10);
    expect(notifikasi, 1);
  });

  test('kurangi menghapus porsi terakhir; operasi tanpa perubahan aman', () {
    state.tambah(nasi, jumlah: 2);
    state.kurangi(1);
    expect(state.jumlahUntuk(1), 1);
    state.kurangi(1);
    state.kurangi(999);
    state.hapus(999);
    expect(state.items, isEmpty);
    expect(state.totalHarga, 0);

    state.tambah(nasi);
    state.tambah(teh);
    state.hapus(1);
    expect(state.totalHarga, 5000);
    state.kosongkan();
    state.kosongkan();
    expect(state.totalPorsi, 0);
    expect(state.totalHarga, 0);
  });

  test('UI tidak dapat memutasi koleksi dan snapshot lama tetap utuh', () {
    state.tambah(nasi);
    final snapshot = state.items;
    expect(() => snapshot.clear(), throwsUnsupportedError);

    state.tambah(nasi);
    expect(snapshot.single.jumlah, 1);
    expect(state.items.single.jumlah, 2);
  });
}
```
Pastikan dependency pengujian yang biasanya sudah ada pada proyek Flutter tetap tersedia:
```yaml
dev_dependencies:
  flutter_test:
    sdk: flutter
```

Jalankan:
```bash
dart format test/keranjang_state_test.dart
flutter test test/keranjang_state_test.dart
flutter analyze
```
Hasil yang ditargetkan adalah empat pengujian lulus. Uji ini memeriksa logika state; tabel manual tetap diperlukan untuk memeriksa navigasi, lingkup provider, dan tampilan reaktif.

#### Langkah 5.5 — Gunakan pesan galat sebagai petunjuk.

| Gejala | Penyebab yang diperiksa | Tindakan |
| --- | --- | --- |
| `ProviderNotFoundException` | Context tidak berada di bawah provider; tipe yang dicari tidak cocok; perubahan akar belum diterapkan | Periksa posisi provider di `main`, tipe `KeranjangState`, lalu hot restart |
| Jumlah berbeda antarhalaman | Ada beberapa instance atau masih ada `_porsiDipesan`/daftar lokal | Cari `KeranjangState()` dan salinan data; gunakan instance dari provider |
| Data berubah tetapi UI tidak mengikuti | Tampilan memakai `read`, atau notifikasi terlewat | Gunakan `watch`/`Consumer`/`select` untuk data tampilan; periksa metode mutasi |
| Pesanan masuk dua kali | Form dan halaman pemanggil sama-sama menambah | Tetapkan halaman rinci sebagai satu titik penerima hasil form |
| Galat perubahan ketika widget sedang build | Mutasi state dilakukan langsung pada build | Pindahkan aksi ke callback pengguna; jangan memanggil `tambah` untuk menyusun tampilan |
| `setState() called after dispose()` | Hasil navigasi diterima setelah halaman pemanggil dilepas | Periksa `mounted` setelah `await` dan sebelum `setState` di `finally` |
| Unsupported operation saat mengubah `items` | UI mencoba memodifikasi snapshot terlindungi | Gunakan `tambah`, `kurangi`, `hapus`, atau `kosongkan` |
| Keranjang kosong setelah hot restart | Data hanya berada di memori | Sesuai batas praktikum; persistensi merupakan kebutuhan terpisah |

> **Checkpoint 5:** mahasiswa menunjukkan hasil uji normal, batas porsi, pembatalan, dan keadaan kosong; menjelaskan eksperimen notifikasi; serta mencatat hasil empat unit test.

## 6.6 Rujukan materi
Rujukan internal dipakai untuk menjaga istilah, model data, studi kasus, dan pola pembelajaran. Rujukan resmi dipakai untuk perilaku API. Kode dan skenario keranjang pada modul ini disusun khusus untuk proyek Kantin Informatika.

**Materi kelas:** LKM 04A Widget, Layout, dan Data Dummy; LKM 05A/05B Daftar, Responsif, dan Form; LKM 06 Bagian 1/2 Navigasi dan Routing, tersedia pada folder Materi PAPB.

* [R1] Flutter — Simple app state management.
* [R2] Flutter — Differentiate between ephemeral state and app state.
* [R3] Provider — Package README dan versi.
* [R4] Flutter API — ChangeNotifier.notifyListeners.
* [R5] Flutter API — State.setState.
* [R6] Provider API — ChangeNotifierProvider.
* [R7] Provider — API documentation.
* [R8] Flutter API — Badge.count.
* [R9] Flutter API — IndexedStack.

**Catatan verifikasi modul:** kontrak kode ditinjau terhadap dokumentasi di atas dan model proyek sebelumnya. Empat unit test disediakan untuk dijalankan mahasiswa/asisten. Flutter SDK tidak tersedia pada lingkungan penyusunan dokumen ini, sehingga hasil kompilasi, unit test, dan emulator tidak diklaim sudah dijalankan di sini. Isi kolom bukti pengujian setelah benar-benar menjalankannya pada lingkungan kelas.