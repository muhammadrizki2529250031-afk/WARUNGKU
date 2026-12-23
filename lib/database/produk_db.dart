import '../models/produk.dart';
import '../models/restok.dart';
import 'database_helper.dart';

/// Kumpulan query SQLite khusus untuk tabel `produk` dan `restok`.
class ProdukDb {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<List<Produk>> ambilSemuaProduk({bool hanyaAktif = false}) async {
    final db = await _dbHelper.database;
    final hasil = await db.query(
      'produk',
      where: hanyaAktif ? 'aktif = ?' : null,
      whereArgs: hanyaAktif ? [1] : null,
      orderBy: 'aktif DESC, nama ASC',
    );
    return hasil.map((e) => Produk.fromMap(e)).toList();
  }

  Future<List<Produk>> ambilStokMenipis() async {
    final db = await _dbHelper.database;
    final hasil = await db.query(
      'produk',
      where: 'aktif = 1 AND stok <= stok_minimum',
      orderBy: 'stok ASC, nama ASC',
    );
    return hasil.map((e) => Produk.fromMap(e)).toList();
  }

  Future<List<Restok>> ambilRiwayatRestok(int idProduk) async {
    final db = await _dbHelper.database;
    final hasil = await db.query(
      'restok',
      where: 'id_produk = ?',
      whereArgs: [idProduk],
      orderBy: 'tanggal DESC, id DESC',
    );
    return hasil.map((e) => Restok.fromMap(e)).toList();
  }

  Future<int> tambahProduk(Produk produk) async {
    final db = await _dbHelper.database;
    return await db.insert('produk', produk.toMap());
  }

  Future<int> ubahProduk(Produk produk) async {
    final db = await _dbHelper.database;
    return await db.update(
      'produk',
      produk.toMap(),
      where: 'id = ?',
      whereArgs: [produk.id],
    );
  }

  Future<int> ubahStatusAktif(int idProduk, bool aktif) async {
    final db = await _dbHelper.database;
    return await db.update(
      'produk',
      {'aktif': aktif ? 1 : 0},
      where: 'id = ?',
      whereArgs: [idProduk],
    );
  }

  Future<void> restokProduk({
    required int idProduk,
    required int jumlahMasuk,
    required int hargaModalBaru,
    required String tanggal,
  }) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.insert('restok', {
        'id_produk': idProduk,
        'tanggal': tanggal,
        'jumlah': jumlahMasuk,
        'harga_modal': hargaModalBaru,
      });

      await txn.rawUpdate(
        '''
        UPDATE produk
        SET stok = stok + ?, harga_modal = ?
        WHERE id = ?
        ''',
        [jumlahMasuk, hargaModalBaru, idProduk],
      );
    });
  }
}
