import '../utils/kalkulator_warung.dart';

/// Detail barang per transaksi penjualan (tabel `item_penjualan`).
/// Menyimpan snapshot nama_produk, harga_modal, dan harga_jual saat transaksi terjadi.
class ItemPenjualan {
  final int? id;
  final int idPenjualan;
  final int idProduk;
  final String namaProduk;
  final int jumlah;
  final int hargaModal;
  final int hargaJual;

  const ItemPenjualan({
    this.id,
    required this.idPenjualan,
    required this.idProduk,
    required this.namaProduk,
    required this.jumlah,
    required this.hargaModal,
    required this.hargaJual,
  });

  int get subtotal => KalkulatorWarung.hitungSubtotal(hargaJual, jumlah);

  factory ItemPenjualan.fromMap(Map<String, dynamic> map) {
    return ItemPenjualan(
      id: map['id'] as int?,
      idPenjualan: map['id_penjualan'] as int,
      idProduk: map['id_produk'] as int,
      namaProduk: map['nama_produk'] as String,
      jumlah: map['jumlah'] as int,
      hargaModal: map['harga_modal'] as int,
      hargaJual: map['harga_jual'] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'id_penjualan': idPenjualan,
      'id_produk': idProduk,
      'nama_produk': namaProduk,
      'jumlah': jumlah,
      'harga_modal': hargaModal,
      'harga_jual': hargaJual,
    };
  }
}
