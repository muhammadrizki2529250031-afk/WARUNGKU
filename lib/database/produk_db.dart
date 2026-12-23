import '../models/produk.dart';
import '../models/restok.dart';
import 'supabase_service.dart';

/// Kumpulan operasi CRUD online (Supabase) untuk tabel `produk` dan `restok`.
class ProdukDb {
  final _db = SupabaseService.client;

  Future<List<Produk>> ambilSemuaProduk({bool hanyaAktif = false}) async {
    var query = _db.from('produk').select();
    if (hanyaAktif) {
      query = query.eq('aktif', 1);
    }
    final hasil = await query
        .order('aktif', ascending: false)
        .order('nama', ascending: true);
    return (hasil as List)
        .map((e) => Produk.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<List<Produk>> ambilStokMenipis() async {
    final semua = await ambilSemuaProduk(hanyaAktif: true);
    final menipis = semua.where((p) => p.stok <= p.stokMinimum).toList();
    menipis.sort((a, b) {
      final cmp = a.stok.compareTo(b.stok);
      return cmp != 0 ? cmp : a.nama.compareTo(b.nama);
    });
    return menipis;
  }

  Future<List<Restok>> ambilRiwayatRestok(int idProduk) async {
    final hasil = await _db
        .from('restok')
        .select()
        .eq('id_produk', idProduk)
        .order('tanggal', ascending: false)
        .order('id', ascending: false);
    return (hasil as List)
        .map((e) => Restok.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<int> tambahProduk(Produk produk) async {
    final data = produk.toMap()..remove('id');
    final res = await _db.from('produk').insert(data).select('id').single();
    return (res['id'] as num).toInt();
  }

  Future<void> ubahProduk(Produk produk) async {
    final data = produk.toMap()..remove('id');
    await _db.from('produk').update(data).eq('id', produk.id!);
  }

  Future<void> ubahStatusAktif(int idProduk, bool aktif) async {
    await _db
        .from('produk')
        .update({'aktif': aktif ? 1 : 0}).eq('id', idProduk);
  }

  Future<void> hapusProduk(int idProduk) async {
    await _db.from('produk').delete().eq('id', idProduk);
  }

  Future<void> restokProduk({
    required int idProduk,
    required int jumlahMasuk,
    required int hargaModalBaru,
    required String tanggal,
  }) async {
    final row = await _db
        .from('produk')
        .select('stok')
        .eq('id', idProduk)
        .single();
    final stokLama = (row['stok'] as num).toInt();

    await _db.from('restok').insert({
      'id_produk': idProduk,
      'tanggal': tanggal,
      'jumlah': jumlahMasuk,
      'harga_modal': hargaModalBaru,
    });

    await _db.from('produk').update({
      'stok': stokLama + jumlahMasuk,
      'harga_modal': hargaModalBaru,
    }).eq('id', idProduk);
  }
}
