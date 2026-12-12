import 'package:shared_preferences/shared_preferences.dart';

class LayananFavorit {
  const LayananFavorit();

  static const String _kunciFavorit = 'produk_favorit';

  Future<Set<int>> ambilFavorit() async {
    final preferensi = await SharedPreferences.getInstance();
    return (preferensi.getStringList(_kunciFavorit) ?? [])
        .map(int.parse)
        .toSet();
  }

  Future<void> aturFavorit(int idProduk, bool disukai) async {
    final preferensi = await SharedPreferences.getInstance();
    final favorit =
        (preferensi.getStringList(_kunciFavorit) ?? []).map(int.parse).toSet();

    if (disukai) {
      favorit.add(idProduk);
    } else {
      favorit.remove(idProduk);
    }

    final berhasil = await preferensi.setStringList(
      _kunciFavorit,
      favorit.map((id) => id.toString()).toList()..sort(),
    );
    if (!berhasil) {
      throw StateError('Favorit produk gagal disimpan.');
    }
  }
}
