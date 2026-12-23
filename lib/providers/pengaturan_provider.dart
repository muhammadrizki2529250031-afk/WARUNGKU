import 'package:flutter/foundation.dart';
import '../database/pengaturan_db.dart';
import '../models/pengaturan_warung.dart';

/// Mengelola profil warung (nama, alamat, no HP, catatan struk).
class PengaturanProvider extends ChangeNotifier {
  final PengaturanDb _db = PengaturanDb();

  PengaturanWarung _data = const PengaturanWarung();
  bool _isLoading = false;

  PengaturanWarung get data => _data;
  bool get isLoading => _isLoading;

  Future<void> muatPengaturan() async {
    _isLoading = true;
    notifyListeners();
    try {
      _data = await _db.ambilPengaturan();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> simpanPengaturan({
    required String namaWarung,
    required String alamat,
    required String noHp,
    required String catatanStruk,
  }) async {
    if (namaWarung.trim().isEmpty) {
      return 'Nama warung tidak boleh kosong.';
    }

    try {
      final baru = PengaturanWarung(
        namaWarung: namaWarung.trim(),
        alamat: alamat.trim(),
        noHp: noHp.trim(),
        catatanStruk: catatanStruk.trim().isEmpty
            ? 'Terima kasih telah berbelanja!'
            : catatanStruk.trim(),
      );
      await _db.simpanPengaturan(baru);
      _data = baru;
      notifyListeners();
      return null;
    } catch (e) {
      return 'Gagal menyimpan pengaturan warung.';
    }
  }
}
