import 'dart:convert';
import 'supabase_service.dart';

/// Mengelola backup, restore, dan reset seluruh data di database online Supabase.
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  DatabaseHelper._init();

  final _db = SupabaseService.client;

  /// Mengekspor seluruh isi database Supabase ke format JSON string untuk backup.
  Future<String> exportBackupJson() async {
    final data = {
      'versi_backup': 2,
      'sumber': 'supabase_online',
      'dibuat_pada': DateTime.now().toIso8601String(),
      'pengaturan': await _db.from('pengaturan').select(),
      'produk': await _db.from('produk').select().order('id'),
      'pelanggan': await _db.from('pelanggan').select().order('id'),
      'penjualan': await _db.from('penjualan').select().order('id'),
      'item_penjualan': await _db.from('item_penjualan').select().order('id'),
      'bayar_kasbon': await _db.from('bayar_kasbon').select().order('id'),
      'restok': await _db.from('restok').select().order('id'),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Mengimpor data dari string JSON backup ke Supabase.
  Future<void> importBackupJson(String jsonStr) async {
    final decoded = jsonDecode(jsonStr);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Format backup tidak valid.');
    }

    await resetSemuaData();
    await _db.from('pengaturan').delete().neq('kunci', '');

    Future<void> insertList(String table) async {
      final list = decoded[table];
      if (list is List && list.isNotEmpty) {
        final rows = list
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        if (rows.isNotEmpty) {
          await _db.from(table).upsert(rows);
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
  }

  /// Menghapus seluruh data transaksi, produk, dan pelanggan di Supabase.
  Future<void> resetSemuaData() async {
    await _db.from('item_penjualan').delete().gt('id', 0);
    await _db.from('penjualan').delete().gt('id', 0);
    await _db.from('bayar_kasbon').delete().gt('id', 0);
    await _db.from('restok').delete().gt('id', 0);
    await _db.from('pelanggan').delete().gt('id', 0);
    await _db.from('produk').delete().gt('id', 0);
  }
}
