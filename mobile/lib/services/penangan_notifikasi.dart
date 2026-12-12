// Logika notifikasi untuk 3 kondisi aplikasi, dipisah dari Firebase agar
// bisa diuji tanpa perangkat:
//
// | Kondisi            | Sumber Firebase            | Yang dilakukan                     |
// |--------------------|----------------------------|------------------------------------|
// | dibuka (foreground) | FirebaseMessaging.onMessage | tampilkan notifikasi lokal* + muat |
// |                    |                            | ulang data pesanan                 |
// | latar (background) | onMessageOpenedApp (diketuk)| muat ulang + buka rincian pesanan  |
// | ditutup (terminated)| getInitialMessage (diketuk) | buka rincian pesanan saat start   |
//
// *Android tidak menampilkan notifikasi FCM sendiri ketika aplikasi sedang
//  terbuka, jadi aplikasi menampilkannya lewat flutter_local_notifications.
//  Saat di latar/ditutup, sistem Android yang menampilkannya.

enum KondisiAplikasi { dibuka, latar, ditutup }

// Isi pesan FCM yang relevan bagi aplikasi (bebas dari tipe Firebase).
class PesanNotifikasi {
  final String? judul;
  final String? isi;
  final Map<String, dynamic> data;

  const PesanNotifikasi({this.judul, this.isi, this.data = const {}});

  // Server mengirim data {"jenis": "pesanan", "pesanan_id": "12"}
  int? get idPesanan => int.tryParse('${data['pesanan_id'] ?? ''}');
}

class PenanganNotifikasi {
  final void Function(int idPesanan) bukaPesanan;
  final Future<void> Function(int? idPesanan) segarkan;
  final Future<void> Function(String judul, String isi, int? idPesanan)
      tampilkanLokal;

  PenanganNotifikasi({
    required this.bukaPesanan,
    required this.segarkan,
    required this.tampilkanLokal,
  });

  Future<void> tangani(PesanNotifikasi pesan, KondisiAplikasi kondisi) async {
    final id = pesan.idPesanan;
    switch (kondisi) {
      case KondisiAplikasi.dibuka:
        await tampilkanLokal(
          pesan.judul ?? 'Zenvorā',
          pesan.isi ?? 'Ada pembaruan pesanan Anda.',
          id,
        );
        await segarkan(id);
      case KondisiAplikasi.latar:
        // Data di memori mungkin usang selama aplikasi di latar
        await segarkan(id);
        if (id != null) bukaPesanan(id);
      case KondisiAplikasi.ditutup:
        // Aplikasi baru dimulai: data dimuat segar oleh halaman yang dibuka
        if (id != null) bukaPesanan(id);
    }
  }

  // Notifikasi lokal (yang tampil saat aplikasi dibuka) diketuk
  void saatNotifikasiLokalDiketuk(String? payload) {
    final id = int.tryParse(payload ?? '');
    if (id != null) bukaPesanan(id);
  }
}
