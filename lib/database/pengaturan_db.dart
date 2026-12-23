import '../models/pengaturan_warung.dart';
import 'supabase_service.dart';

/// Query online (Supabase) untuk menyimpan dan membaca profil warung di tabel `pengaturan`.
class PengaturanDb {
  final _db = SupabaseService.client;

  Future<PengaturanWarung> ambilPengaturan() async {
    final rows = await _db.from('pengaturan').select();
    final map = <String, String>{};
    for (final row in (rows as List)) {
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
    final entri = [
      {'kunci': 'nama_warung', 'nilai': data.namaWarung},
      {'kunci': 'alamat', 'nilai': data.alamat},
      {'kunci': 'no_hp', 'nilai': data.noHp},
      {'kunci': 'catatan_struk', 'nilai': data.catatanStruk},
    ];
    await _db.from('pengaturan').upsert(entri);
  }
}
