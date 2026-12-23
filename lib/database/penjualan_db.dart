import '../models/item_penjualan.dart';
import '../models/keranjang_item.dart';
import '../models/penjualan.dart';
import 'supabase_service.dart';

/// Kumpulan operasi CRUD online (Supabase) untuk transaksi penjualan & riwayat.
class PenjualanDb {
  final _db = SupabaseService.client;

  Future<int> simpanTransaksi({
    required Penjualan penjualan,
    required List<KeranjangItem> items,
  }) async {
    // 1. Cek ketersediaan stok terbaru di Supabase sebelum menyimpan
    final stokMap = <int, int>{};
    for (final item in items) {
      final row = await _db
          .from('produk')
          .select('stok, nama')
          .eq('id', item.produk.id!)
          .maybeSingle();
      if (row == null) {
        throw Exception('Produk ${item.produk.nama} tidak ditemukan.');
      }
      final stokTersedia = (row['stok'] as num).toInt();
      if (stokTersedia < item.jumlah) {
        throw Exception(
          'Stok ${item.produk.nama} tidak mencukupi (tersisa $stokTersedia).',
        );
      }
      stokMap[item.produk.id!] = stokTersedia;
    }

    // 2. Simpan header penjualan
    final headerData = penjualan.toMap()..remove('id');
    final headerRes =
        await _db.from('penjualan').insert(headerData).select('id').single();
    final idPenjualan = (headerRes['id'] as num).toInt();

    // 3. Simpan semua item_penjualan dan kurangi stok produk
    final itemRows = items.map((item) {
      return {
        'id_penjualan': idPenjualan,
        'id_produk': item.produk.id!,
        'nama_produk': item.produk.nama,
        'jumlah': item.jumlah,
        'harga_modal': item.produk.hargaModal,
        'harga_jual': item.produk.hargaJual,
      };
    }).toList();

    await _db.from('item_penjualan').insert(itemRows);

    for (final item in items) {
      final stokBaru = stokMap[item.produk.id!]! - item.jumlah;
      await _db
          .from('produk')
          .update({'stok': stokBaru}).eq('id', item.produk.id!);
    }

    return idPenjualan;
  }

  Future<List<Penjualan>> ambilRiwayat({
    String? tanggalMulai,
    String? tanggalSelesai,
  }) async {
    var query = _db.from('penjualan').select('*, pelanggan(nama)');

    if (tanggalMulai != null) {
      query = query.gte('tanggal', tanggalMulai);
    }
    if (tanggalSelesai != null) {
      query = query.lte('tanggal', tanggalSelesai);
    }

    final hasil = await query
        .order('tanggal', ascending: false)
        .order('id', ascending: false);

    return (hasil as List).map((raw) {
      final row = Map<String, dynamic>.from(raw as Map);
      final pel = row['pelanggan'];
      if (pel is Map) {
        row['nama_pelanggan'] = pel['nama'];
      }
      return Penjualan.fromMap(row);
    }).toList();
  }

  Future<({Penjualan penjualan, List<ItemPenjualan> items})>
      ambilDetailPenjualan(int idPenjualan) async {
    final headerRaw = await _db
        .from('penjualan')
        .select('*, pelanggan(nama)')
        .eq('id', idPenjualan)
        .maybeSingle();

    if (headerRaw == null) {
      throw Exception('Transaksi #$idPenjualan tidak ditemukan.');
    }

    final headerMap = Map<String, dynamic>.from(headerRaw);
    final pel = headerMap['pelanggan'];
    if (pel is Map) {
      headerMap['nama_pelanggan'] = pel['nama'];
    }

    final itemRows = await _db
        .from('item_penjualan')
        .select()
        .eq('id_penjualan', idPenjualan)
        .order('id', ascending: true);

    return (
      penjualan: Penjualan.fromMap(headerMap),
      items: (itemRows as List)
          .map((e) => ItemPenjualan.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }

  /// Menghapus transaksi sekaligus mengembalikan stok produk.
  Future<void> hapusTransaksi(int idPenjualan) async {
    final detail = await ambilDetailPenjualan(idPenjualan);
    for (final item in detail.items) {
      final prod = await _db
          .from('produk')
          .select('stok')
          .eq('id', item.idProduk)
          .maybeSingle();
      if (prod != null) {
        final stokSekarang = (prod['stok'] as num).toInt();
        await _db
            .from('produk')
            .update({'stok': stokSekarang + item.jumlah}).eq('id', item.idProduk);
      }
    }
    await _db.from('penjualan').delete().eq('id', idPenjualan);
  }
}
