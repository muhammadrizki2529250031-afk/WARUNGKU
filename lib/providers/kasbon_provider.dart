import 'package:flutter/foundation.dart';
import '../database/kasbon_db.dart';
import '../models/bayar_kasbon.dart';
import '../models/pelanggan.dart';
import '../models/penjualan.dart';
import '../utils/formatters.dart';

enum FilterStatusKasbon { semua, belumLunas, lunas }

/// Mengelola daftar pelanggan, filter status kasbon, tambah/edit pelanggan, dan pembayaran utang.
class KasbonProvider extends ChangeNotifier {
  final KasbonDb _kasbonDb = KasbonDb();

  List<RingkasanKasbon> _daftarKasbon = [];
  int _totalKasbonBelumLunas = 0;
  bool _isLoading = false;
  String? _errorMessage;
  String _kataKunci = '';
  FilterStatusKasbon _filterStatus = FilterStatusKasbon.semua;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get kataKunci => _kataKunci;
  FilterStatusKasbon get filterStatus => _filterStatus;
  List<RingkasanKasbon> get semuaKasbon => _daftarKasbon;
  int get totalKasbonBelumLunas => _totalKasbonBelumLunas;

  List<RingkasanKasbon> get kasbonTerfilter {
    Iterable<RingkasanKasbon> hasil = _daftarKasbon;

    switch (_filterStatus) {
      case FilterStatusKasbon.semua:
        break;
      case FilterStatusKasbon.belumLunas:
        hasil = hasil.where((item) => item.sisaUtang > 0);
        break;
      case FilterStatusKasbon.lunas:
        hasil = hasil.where((item) => item.sisaUtang == 0);
        break;
    }

    if (_kataKunci.trim().isNotEmpty) {
      final query = _kataKunci.toLowerCase();
      hasil = hasil
          .where((item) => item.pelanggan.nama.toLowerCase().contains(query));
    }
    return hasil.toList();
  }

  void setKataKunci(String nilai) {
    _kataKunci = nilai;
    notifyListeners();
  }

  void setFilterStatus(FilterStatusKasbon filter) {
    _filterStatus = filter;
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

  Future<String?> ubahPelanggan({
    required int idPelanggan,
    required String nama,
    String noHp = '',
  }) async {
    if (nama.trim().isEmpty) {
      return 'Nama pelanggan tidak boleh kosong.';
    }

    try {
      await _kasbonDb.ubahPelanggan(
        idPelanggan: idPelanggan,
        nama: nama.trim(),
        noHp: noHp.trim(),
      );
      await muatKasbon();
      return null;
    } catch (e) {
      return 'Gagal memperbarui data pelanggan.';
    }
  }

  Future<String?> hapusPelanggan(int idPelanggan) async {
    try {
      await _kasbonDb.hapusPelanggan(idPelanggan);
      await muatKasbon();
      return null;
    } catch (e) {
      return 'Pelanggan tidak bisa dihapus karena sudah memiliki riwayat kasbon.';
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
