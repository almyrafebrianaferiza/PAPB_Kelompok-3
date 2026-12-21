class Kurir {
  final int id;
  final String nama;
  final String wilayah;
  final String zona;
  final int tarifPerKg;
  final int maxBeratGram;
  final int beratKgTertagih;
  final int ongkir;
  final int totalEstimasi;
  final bool bisaDipakai;
  final String? alasan;

  Kurir({
    required this.id,
    required this.nama,
    required this.wilayah,
    this.zona = '',
    required this.tarifPerKg,
    this.maxBeratGram = 0,
    required this.beratKgTertagih,
    required this.ongkir,
    required this.totalEstimasi,
    this.bisaDipakai = true,
    this.alasan,
  });

  factory Kurir.fromJson(Map<String, dynamic> json) {
    return Kurir(
      id: json['id'] as int,
      nama: json['nama'] as String,
      wilayah: json['wilayah'] as String,
      zona: json['zona'] as String? ?? '',
      tarifPerKg: json['tarif_per_kg'] as int,
      maxBeratGram: json['max_berat_gram'] as int? ?? 0,
      beratKgTertagih: json['berat_kg_tertagih'] as int? ?? 0,
      ongkir: json['ongkir'] as int? ?? 0,
      totalEstimasi: json['total_estimasi'] as int? ?? 0,
      bisaDipakai: json['bisa_dipakai'] as bool? ?? true,
      alasan: json['alasan'] as String?,
    );
  }
}
