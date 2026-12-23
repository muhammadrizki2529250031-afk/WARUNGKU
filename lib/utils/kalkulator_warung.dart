/// Kumpulan fungsi perhitungan murni sesuai aturan bisnis Warungku.
/// Dipisah di sini agar mudah diuji dengan unit test.
class KalkulatorWarung {
  /// Menghitung subtotal satu barang: harga_jual x jumlah
  static int hitungSubtotal(int hargaJual, int jumlah) {
    if (hargaJual < 0 || jumlah < 0) return 0;
    return hargaJual * jumlah;
  }

  /// Menghitung kembalian tunai: uang_diterima - total
  static int hitungKembalian(int uangDiterima, int total) {
    return uangDiterima - total;
  }

  /// Menghitung laba kotor: omzet - modal_barang_terjual
  static int hitungLabaKotor(int omzet, int modalBarangTerjual) {
    return omzet - modalBarangTerjual;
  }

  /// Menghitung sisa kasbon: total_penjualan_kasbon - total_pembayaran
  static int hitungSisaKasbon(int totalKasbon, int totalPembayaran) {
    final sisa = totalKasbon - totalPembayaran;
    return sisa < 0 ? 0 : sisa;
  }
}
