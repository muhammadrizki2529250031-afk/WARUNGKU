import 'package:flutter/foundation.dart';
import '../database/kasbon_db.dart';
import '../models/bayar_kasbon.dart';
import '../models/pelanggan.dart';
import '../models/penjualan.dart';
import '../utils/formatters.dart';

/// Mengelola daftar pelanggan, kasbon, tambah pelanggan, dan pembayaran utang.
class KasbonProvider extends ChangeNotifier {
  final KasbonDb _kasbonDb = KasbonDb();

  List<RingkasanKasbon> _daftarKasbon = [];
  int _totalKasbonBelumLunas = 0;
  bool _isLoading = false;
  String? _errorMessage;
  String _kataKunci = '';

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get kataKunci => _kataKunci;
  List<RingkasanKasbon> get semuaKasbon => _daftarKasbon;
  int get totalKasbonBelumLunas => _totalKasbonBelumLunas;

  List<RingkasanKasbon> get kasbonTerfilter {
    if (_kataKunci.trim().isEmpty) return _daftarKasbon;
    final query = _kataKunci.toLowerCase();
    return _daftarKasbon
        .where((item) => item.pelanggan.nama.toLowerCase().contains(query))
        .toList();
  }

  void setKataKunci(String nilai) {
    _kataKunci = nilai;
    notifyListeners();
  }

  Future<void> muatKasbon() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _daftarKasbon = await _kasbonDb.ambilDaftarKasbon();
      _totalKasbonBelumLunas =
          _daftarKasbon.fold<int>(0, (sum, item) => sum + item.sisaUtang);
    } catch (e) {
      _errorMessage = 'Gagal memuat data kasbon.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<({int? idPelanggan, String? error})> tambahPelanggan({
    required String nama,
    String noHp = '',
  }) async {
    if (nama.trim().isEmpty) {
      return (idPelanggan: null, error: 'Nama pelanggan tidak boleh kosong.');
    }

    try {
      final idBaru = await _kasbonDb.tambahPelanggan(
        Pelanggan(
          nama: nama.trim(),
          noHp: noHp.trim(),
          dibuatPada: Formatters.toDbString(DateTime.now()),
        ),
      );
      await muatKasbon();
      return (idPelanggan: idBaru, error: null);
    } catch (e) {
      return (idPelanggan: null, error: 'Gagal menambah pelanggan baru.');
    }
  }

  Future<
      ({
        Pelanggan pelanggan,
        List<Penjualan> belanjaKasbon,
        List<BayarKasbon> riwayatBayar,
      })> ambilDetailKasbon(int idPelanggan) {
    return _kasbonDb.ambilDetailKasbon(idPelanggan);
  }

  Future<String?> bayarKasbon({
    required int idPelanggan,
    required int nominal,
    required int sisaUtangSaatIni,
  }) async {
    if (nominal <= 0) {
      return 'Nominal pembayaran harus lebih dari 0.';
    }
    if (nominal > sisaUtangSaatIni) {
      return 'Pembayaran tidak boleh melebihi sisa utang (${Formatters.formatRupiah(sisaUtangSaatIni)}).';
    }

    try {
      await _kasbonDb.bayarKasbon(
        BayarKasbon(
          idPelanggan: idPelanggan,
          tanggal: Formatters.toDbString(DateTime.now()),
          nominal: nominal,
        ),
      );
      await muatKasbon();
      return null;
    } catch (e) {
      return 'Gagal menyimpan pembayaran kasbon.';
    }
  }
}
