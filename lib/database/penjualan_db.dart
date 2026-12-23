import '../models/item_penjualan.dart';
import '../models/keranjang_item.dart';
import '../models/penjualan.dart';
import 'database_helper.dart';

/// Kumpulan query SQLite untuk transaksi penjualan, item penjualan, dan riwayat.
class PenjualanDb {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  /// Menyimpan penjualan, item_penjualan, dan mengurangi stok produk
  /// dalam SATU database transaction agar data selalu konsisten.
  Future<int> simpanTransaksi({
    required Penjualan penjualan,
    required List<KeranjangItem> items,
  }) async {
    final db = await _dbHelper.database;

    return await db.transaction<int>((txn) async {
      // 1. Cek ketersediaan stok terbaru di database sebelum menyimpan
      for (final item in items) {
        final rows = await txn.query(
          'produk',
          columns: ['stok', 'nama'],
          where: 'id = ?',
          whereArgs: [item.produk.id],
        );
        if (rows.isEmpty) {
          throw Exception('Produk ${item.produk.nama} tidak ditemukan.');
        }
        final stokTersedia = rows.first['stok'] as int;
        if (stokTersedia < item.jumlah) {
          throw Exception(
            'Stok ${item.produk.nama} tidak mencukupi (tersisa $stokTersedia).',
          );
        }
      }

      // 2. Simpan header penjualan
      final idPenjualan = await txn.insert('penjualan', penjualan.toMap());

      // 3. Simpan setiap item dan kurangi stok produk
      for (final item in items) {
        await txn.insert('item_penjualan', {
          'id_penjualan': idPenjualan,
          'id_produk': item.produk.id,
          'nama_produk': item.produk.nama,
          'jumlah': item.jumlah,
          'harga_modal': item.produk.hargaModal,
          'harga_jual': item.produk.hargaJual,
        });

        await txn.rawUpdate(
          'UPDATE produk SET stok = stok - ? WHERE id = ?',
          [item.jumlah, item.produk.id],
        );
      }

      return idPenjualan;
    });
  }

  /// Mengambil daftar riwayat transaksi (terbaru di atas), opsional filter tanggal.
  Future<List<Penjualan>> ambilRiwayat({
    String? tanggalMulai,
    String? tanggalSelesai,
  }) async {
    final db = await _dbHelper.database;
    final whereParts = <String>[];
    final args = <Object?>[];

    if (tanggalMulai != null) {
      whereParts.add('p.tanggal >= ?');
      args.add(tanggalMulai);
    }
    if (tanggalSelesai != null) {
      whereParts.add('p.tanggal <= ?');
      args.add(tanggalSelesai);
    }

    final whereClause =
        whereParts.isEmpty ? '' : 'WHERE ${whereParts.join(' AND ')}';

    final hasil = await db.rawQuery('''
      SELECT p.*, pel.nama AS nama_pelanggan
      FROM penjualan p
      LEFT JOIN pelanggan pel ON p.id_pelanggan = pel.id
      $whereClause
      ORDER BY p.tanggal DESC, p.id DESC
    ''', args);

    return hasil.map((e) => Penjualan.fromMap(e)).toList();
  }

  /// Mengambil satu header penjualan beserta seluruh daftar itemnya untuk struk.
  Future<({Penjualan penjualan, List<ItemPenjualan> items})>
      ambilDetailPenjualan(int idPenjualan) async {
    final db = await _dbHelper.database;

    final headerRows = await db.rawQuery('''
      SELECT p.*, pel.nama AS nama_pelanggan
      FROM penjualan p
      LEFT JOIN pelanggan pel ON p.id_pelanggan = pel.id
      WHERE p.id = ?
    ''', [idPenjualan]);

    if (headerRows.isEmpty) {
      throw Exception('Transaksi #$idPenjualan tidak ditemukan.');
    }

    final itemRows = await db.query(
      'item_penjualan',
      where: 'id_penjualan = ?',
      whereArgs: [idPenjualan],
      orderBy: 'id ASC',
    );

    return (
      penjualan: Penjualan.fromMap(headerRows.first),
      items: itemRows.map((e) => ItemPenjualan.fromMap(e)).toList(),
    );
  }
}
