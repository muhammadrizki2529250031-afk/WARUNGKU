import '../models/bayar_kasbon.dart';
import '../models/pelanggan.dart';
import '../models/penjualan.dart';
import 'database_helper.dart';

/// Kumpulan query SQLite untuk pelanggan dan kasbon.
class KasbonDb {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<List<RingkasanKasbon>> ambilDaftarKasbon() async {
    final db = await _dbHelper.database;
    final hasil = await db.rawQuery('''
      SELECT
        pel.id,
        pel.nama,
        pel.no_hp,
        pel.dibuat_pada,
        COALESCE((
          SELECT SUM(p.total)
          FROM penjualan p
          WHERE p.id_pelanggan = pel.id AND p.metode = 'kasbon'
        ), 0) AS total_kasbon,
        COALESCE((
          SELECT SUM(b.nominal)
          FROM bayar_kasbon b
          WHERE b.id_pelanggan = pel.id
        ), 0) AS total_bayar
      FROM pelanggan pel
      ORDER BY (total_kasbon - total_bayar) DESC, pel.nama ASC
    ''');

    return hasil.map((row) {
      return RingkasanKasbon(
        pelanggan: Pelanggan.fromMap(row),
        totalKasbon: row['total_kasbon'] as int,
        totalBayar: row['total_bayar'] as int,
      );
    }).toList();
  }

  Future<int> tambahPelanggan(Pelanggan pelanggan) async {
    final db = await _dbHelper.database;
    return await db.insert('pelanggan', pelanggan.toMap());
  }

  Future<int> ubahPelanggan({
    required int idPelanggan,
    required String nama,
    required String noHp,
  }) async {
    final db = await _dbHelper.database;
    return await db.update(
      'pelanggan',
      {'nama': nama, 'no_hp': noHp},
      where: 'id = ?',
      whereArgs: [idPelanggan],
    );
  }

  Future<
      ({
        Pelanggan pelanggan,
        List<Penjualan> belanjaKasbon,
        List<BayarKasbon> riwayatBayar,
      })> ambilDetailKasbon(int idPelanggan) async {
    final db = await _dbHelper.database;

    final pelRows = await db.query(
      'pelanggan',
      where: 'id = ?',
      whereArgs: [idPelanggan],
    );
    if (pelRows.isEmpty) {
      throw Exception('Pelanggan tidak ditemukan.');
    }

    final belanjaRows = await db.query(
      'penjualan',
      where: "id_pelanggan = ? AND metode = 'kasbon'",
      whereArgs: [idPelanggan],
      orderBy: 'tanggal DESC, id DESC',
    );

    final bayarRows = await db.query(
      'bayar_kasbon',
      where: 'id_pelanggan = ?',
      whereArgs: [idPelanggan],
      orderBy: 'tanggal DESC, id DESC',
    );

    return (
      pelanggan: Pelanggan.fromMap(pelRows.first),
      belanjaKasbon: belanjaRows.map((e) => Penjualan.fromMap(e)).toList(),
      riwayatBayar: bayarRows.map((e) => BayarKasbon.fromMap(e)).toList(),
    );
  }

  Future<int> bayarKasbon(BayarKasbon bayar) async {
    final db = await _dbHelper.database;
    return await db.insert('bayar_kasbon', bayar.toMap());
  }

  Future<int> ambilTotalKasbonBelumLunas() async {
    final daftar = await ambilDaftarKasbon();
    return daftar.fold<int>(0, (sum, item) => sum + item.sisaUtang);
  }
}
