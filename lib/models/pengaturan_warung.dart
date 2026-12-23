/// Profil dan pengaturan warung yang tampil di Beranda dan Struk.
class PengaturanWarung {
  final String namaWarung;
  final String alamat;
  final String noHp;
  final String catatanStruk;

  const PengaturanWarung({
    this.namaWarung = 'Warungku',
    this.alamat = '',
    this.noHp = '',
    this.catatanStruk = 'Terima kasih telah berbelanja!',
  });

  PengaturanWarung copyWith({
    String? namaWarung,
    String? alamat,
    String? noHp,
    String? catatanStruk,
  }) {
    return PengaturanWarung(
      namaWarung: namaWarung ?? this.namaWarung,
      alamat: alamat ?? this.alamat,
      noHp: noHp ?? this.noHp,
      catatanStruk: catatanStruk ?? this.catatanStruk,
    );
  }
}
