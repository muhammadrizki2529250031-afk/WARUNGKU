import 'dart:convert';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Mengelola koneksi SQLite dan pembuatan seluruh tabel Warungku.
/// Menggunakan pola Singleton agar hanya ada 1 koneksi database yang aktif.
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  /// Mengambil instance database; membuat file database jika belum ada.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDb('warungku.db');
    return _database!;
  }

  Future<Database> _initDb(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    return await openDatabase(
      path,
      version: 2,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDb,
      onUpgrade: _upgradeDb,
    );
  }

  /// Membuat seluruh tabel utama saat aplikasi pertama kali dijalankan.
  Future<void> _createDb(Database db, int version) async {
    await db.execute('''
      CREATE TABLE produk (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        harga_modal INTEGER NOT NULL,
        harga_jual INTEGER NOT NULL,
        stok INTEGER NOT NULL DEFAULT 0,
        stok_minimum INTEGER NOT NULL DEFAULT 5,
        aktif INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE pelanggan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        no_hp TEXT NOT NULL DEFAULT '',
        dibuat_pada TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE penjualan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tanggal TEXT NOT NULL,
        total INTEGER NOT NULL,
        metode TEXT NOT NULL,
        uang_diterima INTEGER NOT NULL DEFAULT 0,
        kembalian INTEGER NOT NULL DEFAULT 0,
        id_pelanggan INTEGER,
        FOREIGN KEY (id_pelanggan) REFERENCES pelanggan(id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE item_penjualan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        id_penjualan INTEGER NOT NULL,
        id_produk INTEGER NOT NULL,
        nama_produk TEXT NOT NULL,
        jumlah INTEGER NOT NULL,
        harga_modal INTEGER NOT NULL,
        harga_jual INTEGER NOT NULL,
        FOREIGN KEY (id_penjualan) REFERENCES penjualan(id) ON DELETE CASCADE,
        FOREIGN KEY (id_produk) REFERENCES produk(id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE bayar_kasbon (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        id_pelanggan INTEGER NOT NULL,
        tanggal TEXT NOT NULL,
        nominal INTEGER NOT NULL,
        FOREIGN KEY (id_pelanggan) REFERENCES pelanggan(id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE restok (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        id_produk INTEGER NOT NULL,
        tanggal TEXT NOT NULL,
        jumlah INTEGER NOT NULL,
        harga_modal INTEGER NOT NULL,
        FOREIGN KEY (id_produk) REFERENCES produk(id) ON DELETE RESTRICT
      )
    ''');

    await _buatTabelPengaturan(db);
  }

  Future<void> _upgradeDb(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _buatTabelPengaturan(db);
    }
  }

  Future<void> _buatTabelPengaturan(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pengaturan (
        kunci TEXT PRIMARY KEY,
        nilai TEXT NOT NULL
      )
    ''');
  }

  /// Mengekspor seluruh isi database ke format JSON string untuk backup.
  Future<String> exportBackupJson() async {
    final db = await database;
    final data = {
      'versi_backup': 1,
      'dibuat_pada': DateTime.now().toIso8601String(),
      'pengaturan': await db.query('pengaturan'),
      'produk': await db.query('produk'),
      'pelanggan': await db.query('pelanggan'),
      'penjualan': await db.query('penjualan'),
      'item_penjualan': await db.query('item_penjualan'),
      'bayar_kasbon': await db.query('bayar_kasbon'),
      'restok': await db.query('restok'),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Mengimpor data dari string JSON backup (menggantikan data saat ini).
  Future<void> importBackupJson(String jsonStr) async {
    final decoded = jsonDecode(jsonStr);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Format backup tidak valid.');
    }

    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('item_penjualan');
      await txn.delete('penjualan');
      await txn.delete('bayar_kasbon');
      await txn.delete('restok');
      await txn.delete('pelanggan');
      await txn.delete('produk');
      await txn.delete('pengaturan');

      Future<void> insertList(String table) async {
        final list = decoded[table];
        if (list is List) {
          for (final item in list) {
            if (item is Map) {
              await txn.insert(
                table,
                Map<String, Object?>.from(item),
                conflictAlgorithm: ConflictAlgorithm.replace,
              );
            }
          }
        }
      }

      await insertList('pengaturan');
      await insertList('produk');
      await insertList('pelanggan');
      await insertList('penjualan');
      await insertList('item_penjualan');
      await insertList('bayar_kasbon');
      await insertList('restok');
    });
  }

  /// Menghapus seluruh data transaksi, produk, dan pelanggan untuk mulai bersih.
  Future<void> resetSemuaData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('item_penjualan');
      await txn.delete('penjualan');
      await txn.delete('bayar_kasbon');
      await txn.delete('restok');
      await txn.delete('pelanggan');
      await txn.delete('produk');
    });
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
