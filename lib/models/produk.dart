/// Representasi data satu barang dagangan di warung.
class Produk {
  final int? id;
  final String nama;
  final int hargaModal;
  final int hargaJual;
  final int stok;
  final int stokMinimum;
  final bool aktif;

  const Produk({
    this.id,
    required this.nama,
    required this.hargaModal,
    required this.hargaJual,
    required this.stok,
    required this.stokMinimum,
    this.aktif = true,
  });

  /// Mengembalikan true jika produk masih aktif dan stok sudah mencapai/di bawah batas minimum.
  bool get isStokMenipis => aktif && stok <= stokMinimum;

  factory Produk.fromMap(Map<String, dynamic> map) {
    return Produk(
      id: map['id'] as int?,
      nama: map['nama'] as String,
      hargaModal: map['harga_modal'] as int,
      hargaJual: map['harga_jual'] as int,
      stok: map['stok'] as int,
      stokMinimum: map['stok_minimum'] as int,
      aktif: (map['aktif'] as int) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'nama': nama,
      'harga_modal': hargaModal,
      'harga_jual': hargaJual,
      'stok': stok,
      'stok_minimum': stokMinimum,
      'aktif': aktif ? 1 : 0,
    };
  }

  Produk copyWith({
    int? id,
    String? nama,
    int? hargaModal,
    int? hargaJual,
    int? stok,
    int? stokMinimum,
    bool? aktif,
  }) {
    return Produk(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      hargaModal: hargaModal ?? this.hargaModal,
      hargaJual: hargaJual ?? this.hargaJual,
      stok: stok ?? this.stok,
      stokMinimum: stokMinimum ?? this.stokMinimum,
      aktif: aktif ?? this.aktif,
    );
  }
}
