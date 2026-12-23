import '../utils/kalkulator_warung.dart';

/// Data pelanggan warung (tabel `pelanggan`).
class Pelanggan {
  final int? id;
  final String nama;
  final String noHp;
  final String dibuatPada;

  const Pelanggan({
    this.id,
    required this.nama,
    this.noHp = '',
    required this.dibuatPada,
  });

  factory Pelanggan.fromMap(Map<String, dynamic> map) {
    return Pelanggan(
      id: map['id'] as int?,
      nama: map['nama'] as String,
      noHp: (map['no_hp'] as String?) ?? '',
      dibuatPada: map['dibuat_pada'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'nama': nama,
      'no_hp': noHp,
      'dibuat_pada': dibuatPada,
    };
  }
}

/// Ringkasan total utang dan pembayaran satu pelanggan untuk daftar Kasbon.
class RingkasanKasbon {
  final Pelanggan pelanggan;
  final int totalKasbon;
  final int totalBayar;

  const RingkasanKasbon({
    required this.pelanggan,
    required this.totalKasbon,
    required this.totalBayar,
  });

  int get sisaUtang =>
      KalkulatorWarung.hitungSisaKasbon(totalKasbon, totalBayar);
}
