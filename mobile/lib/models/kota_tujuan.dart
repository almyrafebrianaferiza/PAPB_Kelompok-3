// Kota tujuan pengiriman. Zona dihitung server dari kota asal toko (Malang):
// "kota" (Malang Raya), "jawa" (luar kota, Pulau Jawa), "nusantara" (luar pulau).
class KotaTujuan {
  final int id;
  final String nama;
  final String provinsi;
  final String zona;
  final String label;

  const KotaTujuan({
    required this.id,
    required this.nama,
    required this.provinsi,
    required this.zona,
    required this.label,
  });

  factory KotaTujuan.fromJson(Map<String, dynamic> json) {
    final nama = (json['nama'] ?? '') as String;
    final provinsi = (json['provinsi'] ?? '') as String;
    return KotaTujuan(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nama: nama,
      provinsi: provinsi,
      zona: (json['zona'] ?? '') as String,
      label: (json['label'] ?? '$nama, $provinsi') as String,
    );
  }

  // Salinan lama (format sebelum zona) tidak bisa dipakai untuk memilih kurir.
  bool get sah => id > 0 && nama.isNotEmpty && zona.isNotEmpty;

  String get namaZona => switch (zona) {
        'kota' => 'Dalam kota',
        'jawa' => 'Luar kota',
        'nusantara' => 'Luar pulau',
        _ => '-',
      };

  // Nama tanpa awalan "Kota"/"Kabupaten", untuk mencocokkan alamat GPS.
  String get namaInti =>
      nama.replaceFirst(RegExp(r'^(Kota|Kabupaten)\s+'), '').trim();

  @override
  bool operator ==(Object other) => other is KotaTujuan && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
