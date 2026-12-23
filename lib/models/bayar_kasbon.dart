/// Catatan pembayaran utang kasbon pelanggan (tabel `bayar_kasbon`).
class BayarKasbon {
  final int? id;
  final int idPelanggan;
  final String tanggal;
  final int nominal;

  const BayarKasbon({
    this.id,
    required this.idPelanggan,
    required this.tanggal,
    required this.nominal,
  });

  factory BayarKasbon.fromMap(Map<String, dynamic> map) {
    return BayarKasbon(
      id: map['id'] as int?,
      idPelanggan: map['id_pelanggan'] as int,
      tanggal: map['tanggal'] as String,
      nominal: map['nominal'] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'id_pelanggan': idPelanggan,
      'tanggal': tanggal,
      'nominal': nominal,
    };
  }
}
