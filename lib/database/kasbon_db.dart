import '../models/bayar_kasbon.dart';
import '../models/pelanggan.dart';
import '../models/penjualan.dart';
import 'supabase_service.dart';

/// Kumpulan operasi CRUD online (Supabase) untuk pelanggan dan kasbon.
class KasbonDb {
  final _db = SupabaseService.client;

  Future<List<RingkasanKasbon>> ambilDaftarKasbon() async {
    final pelRows = await _db.from('pelanggan').select().order('nama');
    final kasbonRows = await _db
        .from('penjualan')
        .select('id_pelanggan, total')
        .eq('metode', 'kasbon');
    final bayarRows =
        await _db.from('bayar_kasbon').select('id_pelanggan, nominal');

    final totalKasbonPerPel = <int, int>{};
    for (final row in (kasbonRows as List)) {
      final idPel = (row['id_pelanggan'] as num?)?.toInt();
      if (idPel != null) {
        totalKasbonPerPel[idPel] =
            (totalKasbonPerPel[idPel] ?? 0) + (row['total'] as num).toInt();
      }
    }

    final totalBayarPerPel = <int, int>{};
    for (final row in (bayarRows as List)) {
      final idPel = (row['id_pelanggan'] as num?)?.toInt();
      if (idPel != null) {
        totalBayarPerPel[idPel] =
            (totalBayarPerPel[idPel] ?? 0) + (row['nominal'] as num).toInt();
      }
    }

    final daftar = (pelRows as List).map((raw) {
      final pel = Pelanggan.fromMap(Map<String, dynamic>.from(raw as Map));
      final idPel = pel.id!;
      return RingkasanKasbon(
        pelanggan: pel,
        totalKasbon: totalKasbonPerPel[idPel] ?? 0,
        totalBayar: totalBayarPerPel[idPel] ?? 0,
      );
    }).toList();

    daftar.sort((a, b) {
      final cmp = b.sisaUtang.compareTo(a.sisaUtang);
      return cmp != 0 ? cmp : a.pelanggan.nama.compareTo(b.pelanggan.nama);
    });

    return daftar;
  }

  Future<int> tambahPelanggan(Pelanggan pelanggan) async {
    final data = pelanggan.toMap()..remove('id');
    final res =
        await _db.from('pelanggan').insert(data).select('id').single();
    return (res['id'] as num).toInt();
  }

  Future<void> ubahPelanggan({
    required int idPelanggan,
    required String nama,
    required String noHp,
  }) async {
    await _db
        .from('pelanggan')
        .update({'nama': nama, 'no_hp': noHp}).eq('id', idPelanggan);
  }

  Future<void> hapusPelanggan(int idPelanggan) async {
    await _db.from('pelanggan').delete().eq('id', idPelanggan);
  }

  Future<
      ({
        Pelanggan pelanggan,
        List<Penjualan> belanjaKasbon,
        List<BayarKasbon> riwayatBayar,
      })> ambilDetailKasbon(int idPelanggan) async {
    final pelRaw = await _db
        .from('pelanggan')
        .select()
        .eq('id', idPelanggan)
        .maybeSingle();
    if (pelRaw == null) {
      throw Exception('Pelanggan tidak ditemukan.');
    }

    final belanjaRows = await _db
        .from('penjualan')
        .select()
        .eq('id_pelanggan', idPelanggan)
        .eq('metode', 'kasbon')
        .order('tanggal', ascending: false)
        .order('id', ascending: false);

    final bayarRows = await _db
        .from('bayar_kasbon')
        .select()
        .eq('id_pelanggan', idPelanggan)
        .order('tanggal', ascending: false)
        .order('id', ascending: false);

    return (
      pelanggan: Pelanggan.fromMap(Map<String, dynamic>.from(pelRaw)),
      belanjaKasbon: (belanjaRows as List)
          .map((e) => Penjualan.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      riwayatBayar: (bayarRows as List)
          .map((e) => BayarKasbon.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }

  Future<int> bayarKasbon(BayarKasbon bayar) async {
    final data = bayar.toMap()..remove('id');
    final res =
        await _db.from('bayar_kasbon').insert(data).select('id').single();
    return (res['id'] as num).toInt();
  }

  Future<int> ambilTotalKasbonBelumLunas() async {
    final daftar = await ambilDaftarKasbon();
    return daftar.fold<int>(0, (sum, item) => sum + item.sisaUtang);
  }
}
