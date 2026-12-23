import 'package:flutter/foundation.dart';
import '../database/laporan_db.dart';
import '../models/laporan.dart';
import '../utils/formatters.dart';

enum FilterPeriodeLaporan { hariIni, tujuhHari, bulanIni, rentangTanggal }

/// Mengelola data laporan penjualan, laba, arus kas, grafik 7 hari, dan 5 produk terlaris.
class LaporanProvider extends ChangeNotifier {
  final LaporanDb _laporanDb = LaporanDb();

  FilterPeriodeLaporan _periode = FilterPeriodeLaporan.hariIni;
  DateTime _tanggalMulai = DateTime.now();
  DateTime _tanggalSelesai = DateTime.now();

  RingkasanLaporan _ringkasan = const RingkasanLaporan();
  List<ProdukTerlaris> _produkTerlaris = [];
  List<OmzetHarian> _grafikTujuhHari = [];
  bool _isLoading = false;
  String? _errorMessage;

  FilterPeriodeLaporan get periode => _periode;
  DateTime get tanggalMulai => _tanggalMulai;
  DateTime get tanggalSelesai => _tanggalSelesai;
  RingkasanLaporan get ringkasan => _ringkasan;
  List<ProdukTerlaris> get produkTerlaris => _produkTerlaris;
  List<OmzetHarian> get grafikTujuhHari => _grafikTujuhHari;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> pilihPeriode(
    FilterPeriodeLaporan periodeBaru, {
    DateTime? mulaiKustom,
    DateTime? selesaiKustom,
  }) async {
    _periode = periodeBaru;
    final sekarang = DateTime.now();

    switch (periodeBaru) {
      case FilterPeriodeLaporan.hariIni:
        _tanggalMulai = DateTime(sekarang.year, sekarang.month, sekarang.day);
        _tanggalSelesai =
            DateTime(sekarang.year, sekarang.month, sekarang.day, 23, 59, 59);
        break;
      case FilterPeriodeLaporan.tujuhHari:
        final tujuhHariLalu = sekarang.subtract(const Duration(days: 6));
        _tanggalMulai = DateTime(
          tujuhHariLalu.year,
          tujuhHariLalu.month,
          tujuhHariLalu.day,
        );
        _tanggalSelesai =
            DateTime(sekarang.year, sekarang.month, sekarang.day, 23, 59, 59);
        break;
      case FilterPeriodeLaporan.bulanIni:
        _tanggalMulai = DateTime(sekarang.year, sekarang.month, 1);
        _tanggalSelesai =
            DateTime(sekarang.year, sekarang.month, sekarang.day, 23, 59, 59);
        break;
      case FilterPeriodeLaporan.rentangTanggal:
        final m = mulaiKustom ?? sekarang;
        final s = selesaiKustom ?? sekarang;
        _tanggalMulai = DateTime(m.year, m.month, m.day);
        _tanggalSelesai = DateTime(s.year, s.month, s.day, 23, 59, 59);
        break;
    }

    await muatLaporan();
  }

  Future<void> muatLaporan() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final mulaiStr = Formatters.toDbString(_tanggalMulai);
      final selesaiStr = Formatters.toDbString(_tanggalSelesai);

      _ringkasan =
          await _laporanDb.ambilRingkasanLaporan(mulaiStr, selesaiStr);
      _produkTerlaris =
          await _laporanDb.ambilLimaProdukTerlaris(mulaiStr, selesaiStr);
      _grafikTujuhHari = await _laporanDb.ambilGrafikTujuhHari();
    } catch (e) {
      _errorMessage = 'Gagal memuat laporan.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
