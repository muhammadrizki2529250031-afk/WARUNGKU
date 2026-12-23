import 'package:sqflite/sqflite.dart';
import '../utils/formatters.dart';
import 'database_helper.dart';

/// Mengisi data contoh (20 produk warung, 4 pelanggan, 15 transaksi)
/// hanya jika tabel `produk` masih kosong saat pertama kali aplikasi dibuka.
class SeedData {
  static Future<void> isiJikaKosong() async {
    final db = await DatabaseHelper.instance.database;
    final count = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM produk'),
        ) ??
        0;

    if (count > 0) return;

    await db.transaction((txn) async {
      // 1. 20 Produk Warung (beberapa sengaja dibuat stok menipis / habis)
      final produkList = [
        {'nama': 'Beras 1 Kg', 'modal': 13000, 'jual': 15000, 'stok': 25, 'min': 5},
        {'nama': 'Minyak Goreng 1 L', 'modal': 15500, 'jual': 18000, 'stok': 4, 'min': 5},
        {'nama': 'Gula Pasir 1 Kg', 'modal': 15000, 'jual': 17500, 'stok': 18, 'min': 5},
        {'nama': 'Telur Ayam 1 Kg', 'modal': 26000, 'jual': 29000, 'stok': 3, 'min': 5},
        {'nama': 'Indomie Goreng', 'modal': 2600, 'jual': 3500, 'stok': 40, 'min': 10},
        {'nama': 'Indomie Soto', 'modal': 2500, 'jual': 3500, 'stok': 32, 'min': 10},
        {'nama': 'Kopi Kapal Api Sachet', 'modal': 1400, 'jual': 2000, 'stok': 50, 'min': 10},
        {'nama': 'Teh Sariwangi Kotak', 'modal': 5500, 'jual': 7000, 'stok': 12, 'min': 4},
        {'nama': 'Garam Dapur 250g', 'modal': 2000, 'jual': 3000, 'stok': 20, 'min': 5},
        {'nama': 'Kecap Manis 135ml', 'modal': 6000, 'jual': 7500, 'stok': 10, 'min': 3},
        {'nama': 'Saus Sambal 135ml', 'modal': 5500, 'jual': 7000, 'stok': 14, 'min': 4},
        {'nama': 'Sabun Mandi Lifebuoy', 'modal': 3500, 'jual': 4500, 'stok': 2, 'min': 5},
        {'nama': 'Sampo Sunsilk Sachet', 'modal': 800, 'jual': 1000, 'stok': 60, 'min': 12},
        {'nama': 'Pasta Gigi Pepsodent', 'modal': 7000, 'jual': 9000, 'stok': 9, 'min': 3},
        {'nama': 'Deterjen Rinso 770g', 'modal': 17000, 'jual': 20000, 'stok': 8, 'min': 3},
        {'nama': 'Air Mineral 600ml', 'modal': 2200, 'jual': 3500, 'stok': 36, 'min': 10},
        {'nama': 'Teh Pucuk Harum', 'modal': 3000, 'jual': 4000, 'stok': 24, 'min': 6},
        {'nama': 'Susu Kental Manis', 'modal': 10500, 'jual': 12500, 'stok': 11, 'min': 4},
        {'nama': 'Tepung Terigu 1 Kg', 'modal': 10000, 'jual': 12000, 'stok': 15, 'min': 5},
        {'nama': 'Gas LPG 3 Kg', 'modal': 18000, 'jual': 22000, 'stok': 0, 'min': 3},
      ];

      final produkIds = <int>[];
      for (final p in produkList) {
        final id = await txn.insert('produk', {
          'nama': p['nama'],
          'harga_modal': p['modal'],
          'harga_jual': p['jual'],
          'stok': p['stok'],
          'stok_minimum': p['min'],
          'aktif': 1,
        });
        produkIds.add(id);
      }

      // 2. 4 Pelanggan
      final sekarang = DateTime.now();
      final pelangganData = [
        {'nama': 'Bu Siti', 'hp': '081234567801'},
        {'nama': 'Pak Budi', 'hp': '081234567802'},
        {'nama': 'Mbak Rina', 'hp': '081234567803'},
        {'nama': 'Mas Andi', 'hp': '081234567804'},
      ];

      final pelangganIds = <int>[];
      for (final pel in pelangganData) {
        final id = await txn.insert('pelanggan', {
          'nama': pel['nama'],
          'no_hp': pel['hp'],
          'dibuat_pada': Formatters.toDbString(sekarang),
        });
        pelangganIds.add(id);
      }

      // 3. 15 Transaksi (campuran hari ini dan beberapa hari terakhir, tunai & kasbon)
      for (int i = 0; i < 15; i++) {
        final hariMundur = i < 5 ? 0 : (i < 10 ? 1 : 3);
        final tgl = sekarang.subtract(Duration(days: hariMundur, hours: i));
        final p1 = produkList[i % 10];
        final p2 = produkList[(i + 4) % 15];
        final qty1 = 2;
        final qty2 = 1;

        final total =
            ((p1['jual'] as int) * qty1) + ((p2['jual'] as int) * qty2);
        final isKasbon = i % 4 == 3;
        final idPelanggan = isKasbon ? pelangganIds[i % pelangganIds.length] : null;
        final uangDiterima = isKasbon ? 0 : total + 5000;
        final kembalian = isKasbon ? 0 : 5000;

        final idPenjualan = await txn.insert('penjualan', {
          'tanggal': Formatters.toDbString(tgl),
          'total': total,
          'metode': isKasbon ? 'kasbon' : 'tunai',
          'uang_diterima': uangDiterima,
          'kembalian': kembalian,
          'id_pelanggan': idPelanggan,
        });

        await txn.insert('item_penjualan', {
          'id_penjualan': idPenjualan,
          'id_produk': produkIds[i % 10],
          'nama_produk': p1['nama'],
          'jumlah': qty1,
          'harga_modal': p1['modal'],
          'harga_jual': p1['jual'],
        });

        await txn.insert('item_penjualan', {
          'id_penjualan': idPenjualan,
          'id_produk': produkIds[(i + 4) % 15],
          'nama_produk': p2['nama'],
          'jumlah': qty2,
          'harga_modal': p2['modal'],
          'harga_jual': p2['jual'],
        });
      }

      // 1 Pembayaran kasbon sebagian untuk Bu Siti
      await txn.insert('bayar_kasbon', {
        'id_pelanggan': pelangganIds[0],
        'tanggal': Formatters.toDbString(sekarang),
        'nominal': 15000,
      });
    });
  }
}
