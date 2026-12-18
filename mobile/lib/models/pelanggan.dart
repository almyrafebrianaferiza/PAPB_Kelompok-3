class Pelanggan {
  final int id;
  final String nama;
  final String email;
  final String? noHp;

  Pelanggan({
    required this.id,
    required this.nama,
    required this.email,
    this.noHp,
  });

  factory Pelanggan.fromJson(Map<String, dynamic> json) {
    return Pelanggan(
      id: json['id'] as int,
      nama: json['nama'] as String,
      email: json['email'] as String? ?? '',
      noHp: json['no_hp'] as String?,
    );
  }

  Map<String, dynamic> toJson() =>
      {'id': id, 'nama': nama, 'email': email, 'no_hp': noHp};
}
