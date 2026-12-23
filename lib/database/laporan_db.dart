import '../models/laporan.dart';
import '../utils/kalkulator_warung.dart';
import 'database_helper.dart';

/// Kumpulan query SQLite untuk laporan penjualan, modal, laba, dan produk terlaris.
class LaporanDb {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<RingkasanLaporan> ambilRingkasanLaporan(
    String tanggalMulai,
    String tanggalSelesai,
  ) async {
    final db = await _dbHelper.database;

    final penjualanRows = await db.rawQuery('''
      SELECT
        COUNT(*) AS jumlah_transaksi,
        COALESCE(SUM(total), 0) AS omzet,
        COALESCE(SUM(CASE WHEN metode = 'tunai' THEN total ELSE 0 END), 0) AS penjualan_tunai,
        COALESCE(SUM(CASE WHEN metode = 'kasbon' THEN total ELSE 0 END), 0) AS kasbon_baru
      FROM penjualan
      WHERE tanggal >= ? AND tanggal <= ?
    ''', [tanggalMulai, tanggalSelesai]);

    final modalRows = await db.rawQuery('''
      SELECT
        COALESCE(SUM(ip.harga_modal * ip.jumlah), 0) AS modal_terjual
      FROM item_penjualan ip
      INNER JOIN penjualan p ON ip.id_penjualan = p.id
      WHERE p.tanggal >= ? AND p.tanggal <= ?
    ''', [tanggalMulai, tanggalSelesai]);

    final bayarKasbonRows = await db.rawQuery('''
      SELECT COALESCE(SUM(nominal), 0) AS pembayaran_kasbon
      FROM bayar_kasbon
      WHERE tanggal >= ? AND tanggal <= ?
    ''', [tanggalMulai, tanggalSelesai]);

    final pRow = penjualanRows.first;
    final omzet = pRow['omzet'] as int;
    final penjualanTunai = pRow['penjualan_tunai'] as int;
    final kasbonBaru = pRow['kasbon_baru'] as int;
    final jumlahTransaksi = pRow['jumlah_transaksi'] as int;
    final modalTerjual = modalRows.first['modal_terjual'] as int;
    final pembayaranKasbon =
        bayarKasbonRows.first['pembayaran_kasbon'] as int;

    final labaKotor = KalkulatorWarung.hitungLabaKotor(omzet, modalTerjual);
    final uangDiterima = penjualanTunai + pembayaranKasbon;

    return RingkasanLaporan(
      omzet: omzet,
      modalTerjual: modalTerjual,
      labaKotor: labaKotor,
      penjualanTunai: penjualanTunai,
      kasbonBaru: kasbonBaru,
      pembayaranKasbon: pembayaranKasbon,
      uangDiterima: uangDiterima,
      jumlahTransaksi: jumlahTransaksi,
    );
  }

  Future<List<ProdukTerlaris>> ambilLimaProdukTerlaris(
    String tanggalMulai,
    String tanggalSelesai,
  ) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT
        ip.nama_produk,
        SUM(ip.jumlah) AS total_terjual,
        SUM(ip.harga_jual * ip.jumlah) AS total_omzet
      FROM item_penjualan ip
      INNER JOIN penjualan p ON ip.id_penjualan = p.id
      WHERE p.tanggal >= ? AND p.tanggal <= ?
      GROUP BY ip.id_produk, ip.nama_produk
      ORDER BY total_terjual DESC, total_omzet DESC
      LIMIT 5
    ''', [tanggalMulai, tanggalSelesai]);

    return rows.map((row) {
      return ProdukTerlaris(
        namaProduk: row['nama_produk'] as String,
        totalTerjual: row['total_terjual'] as int,
        totalOmzet: row['total_omzet'] as int,
      );
    }).toList();
  }
}
