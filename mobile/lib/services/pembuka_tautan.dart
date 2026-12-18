import 'package:url_launcher/url_launcher.dart';

// Membuka tautan di browser perangkat (halaman bayar Midtrans). Bisa diganti
// di widget test karena plugin url_launcher tidak tersedia di sana.
typedef PembukaTautan = Future<bool> Function(Uri tautan);

Future<bool> bukaTautanBawaan(Uri tautan) async {
  try {
    return await launchUrl(tautan, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
