/// Header transaksi penjualan (tabel `penjualan`).
class Penjualan {
  final int? id;
  final String tanggal;
  final int total;
  final String metode; // 'tunai' atau 'kasbon'
  final int uangDiterima;
  final int kembalian;
  final int? idPelanggan;
  final String? namaPelanggan; // Diisi dari JOIN saat menampilkan riwayat/struk

  const Penjualan({
    this.id,
    required this.tanggal,
    required this.total,
    required this.metode,
    required this.uangDiterima,
    required this.kembalian,
    this.idPelanggan,
    this.namaPelanggan,
  });

  factory Penjualan.fromMap(Map<String, dynamic> map) {
    return Penjualan(
      id: map['id'] as int?,
      tanggal: map['tanggal'] as String,
      total: map['total'] as int,
      metode: map['metode'] as String,
      uangDiterima: map['uang_diterima'] as int,
      kembalian: map['kembalian'] as int,
      idPelanggan: map['id_pelanggan'] as int?,
      namaPelanggan: map['nama_pelanggan'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'tanggal': tanggal,
      'total': total,
      'metode': metode,
      'uang_diterima': uangDiterima,
      'kembalian': kembalian,
      'id_pelanggan': idPelanggan,
    };
  }
}
