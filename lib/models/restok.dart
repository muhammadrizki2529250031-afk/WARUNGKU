/// Catatan riwayat penambahan stok (restok) barang.
class Restok {
  final int? id;
  final int idProduk;
  final String tanggal;
  final int jumlah;
  final int hargaModal;

  const Restok({
    this.id,
    required this.idProduk,
    required this.tanggal,
    required this.jumlah,
    required this.hargaModal,
  });

  factory Restok.fromMap(Map<String, dynamic> map) {
    return Restok(
      id: map['id'] as int?,
      idProduk: map['id_produk'] as int,
      tanggal: map['tanggal'] as String,
      jumlah: map['jumlah'] as int,
      hargaModal: map['harga_modal'] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'id_produk': idProduk,
      'tanggal': tanggal,
      'jumlah': jumlah,
      'harga_modal': hargaModal,
    };
  }
}
