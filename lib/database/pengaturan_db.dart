import 'package:sqflite/sqflite.dart';
import '../models/pengaturan_warung.dart';
import 'database_helper.dart';

/// Query SQLite untuk menyimpan dan membaca profil warung di tabel `pengaturan`.
class PengaturanDb {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<PengaturanWarung> ambilPengaturan() async {
    final db = await _dbHelper.database;
    final rows = await db.query('pengaturan');
    final map = <String, String>{};
    for (final row in rows) {
      map[row['kunci'] as String] = row['nilai'] as String;
    }

    return PengaturanWarung(
      namaWarung: map['nama_warung'] ?? 'Warungku',
      alamat: map['alamat'] ?? '',
      noHp: map['no_hp'] ?? '',
      catatanStruk: map['catatan_struk'] ?? 'Terima kasih telah berbelanja!',
    );
  }

  Future<void> simpanPengaturan(PengaturanWarung data) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      final entri = {
        'nama_warung': data.namaWarung,
        'alamat': data.alamat,
        'no_hp': data.noHp,
        'catatan_struk': data.catatanStruk,
      };
      for (final e in entri.entries) {
        await txn.insert(
          'pengaturan',
          {'kunci': e.key, 'nilai': e.value},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }
}
