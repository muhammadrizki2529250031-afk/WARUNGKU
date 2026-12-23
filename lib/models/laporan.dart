/// Ringkasan keuangan warung pada rentang tanggal tertentu.
class RingkasanLaporan {
  final int omzet;
  final int modalTerjual;
  final int labaKotor;
  final int penjualanTunai;
  final int kasbonBaru;
  final int pembayaranKasbon;
  final int uangDiterima;
  final int jumlahTransaksi;

  const RingkasanLaporan({
    this.omzet = 0,
    this.modalTerjual = 0,
    this.labaKotor = 0,
    this.penjualanTunai = 0,
    this.kasbonBaru = 0,
    this.pembayaranKasbon = 0,
    this.uangDiterima = 0,
    this.jumlahTransaksi = 0,
  });
}

/// Data produk terlaris pada rentang tanggal tertentu.
class ProdukTerlaris {
  final String namaProduk;
  final int totalTerjual;
  final int totalOmzet;

  const ProdukTerlaris({
    required this.namaProduk,
    required this.totalTerjual,
    required this.totalOmzet,
  });
}

/// Data omzet harian untuk grafik 7 hari terakhir.
class OmzetHarian {
  final DateTime tanggal;
  final int omzet;

  const OmzetHarian({
    required this.tanggal,
    required this.omzet,
  });
}
