import 'package:flutter/foundation.dart';
import '../database/penjualan_db.dart';
import '../models/item_penjualan.dart';
import '../models/penjualan.dart';
import '../utils/formatters.dart';

/// Mengelola daftar riwayat transaksi beserta filter tanggalnya.
class RiwayatProvider extends ChangeNotifier {
  final PenjualanDb _penjualanDb = PenjualanDb();

  List<Penjualan> _daftarTransaksi = [];
  bool _isLoading = false;
  String? _errorMessage;
  DateTime? _tanggalFilter;

  List<Penjualan> get daftarTransaksi => _daftarTransaksi;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  DateTime? get tanggalFilter => _tanggalFilter;

  Future<void> muatRiwayat({DateTime? tanggal}) async {
    _tanggalFilter = tanggal;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      String? mulai;
      String? selesai;
      if (tanggal != null) {
        final awalHari = DateTime(tanggal.year, tanggal.month, tanggal.day);
        final akhirHari =
            DateTime(tanggal.year, tanggal.month, tanggal.day, 23, 59, 59, 999);
        mulai = Formatters.toDbString(awalHari);
        selesai = Formatters.toDbString(akhirHari);
      }

      _daftarTransaksi = await _penjualanDb.ambilRiwayat(
        tanggalMulai: mulai,
        tanggalSelesai: selesai,
      );
    } catch (e) {
      _errorMessage = 'Gagal memuat riwayat transaksi.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<({Penjualan penjualan, List<ItemPenjualan> items})> ambilDetail(
    int idPenjualan,
  ) {
    return _penjualanDb.ambilDetailPenjualan(idPenjualan);
  }
}
