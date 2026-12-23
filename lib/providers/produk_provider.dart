import 'package:flutter/foundation.dart';
import '../database/produk_db.dart';
import '../models/produk.dart';
import '../models/restok.dart';
import '../utils/formatters.dart';

enum FilterStatusProduk { semua, menipis, habis, nonaktif }

/// Mengelola state daftar produk, filter, pencarian, validasi, dan aksi restok.
class ProdukProvider extends ChangeNotifier {
  final ProdukDb _produkDb = ProdukDb();

  List<Produk> _semuaProduk = [];
  List<Produk> _stokMenipis = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _kataKunci = '';
  FilterStatusProduk _filterStatus = FilterStatusProduk.semua;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get kataKunci => _kataKunci;
  FilterStatusProduk get filterStatus => _filterStatus;
  List<Produk> get semuaProduk => _semuaProduk;
  List<Produk> get stokMenipis => _stokMenipis;

  /// Total nilai modal barang yang sedang ada di rak (hanya produk aktif).
  int get totalNilaiModalStok {
    return _semuaProduk
        .where((p) => p.aktif && p.stok > 0)
        .fold(0, (sum, p) => sum + (p.hargaModal * p.stok));
  }

  List<Produk> get produkTerfilter {
    Iterable<Produk> hasil = _semuaProduk;

    switch (_filterStatus) {
      case FilterStatusProduk.semua:
        break;
      case FilterStatusProduk.menipis:
        hasil = hasil.where((p) => p.isStokMenipis);
        break;
      case FilterStatusProduk.habis:
        hasil = hasil.where((p) => p.aktif && p.stok == 0);
        break;
      case FilterStatusProduk.nonaktif:
        hasil = hasil.where((p) => !p.aktif);
        break;
    }

    if (_kataKunci.trim().isNotEmpty) {
      final query = _kataKunci.toLowerCase();
      hasil = hasil.where((p) => p.nama.toLowerCase().contains(query));
    }
    return hasil.toList();
  }

  List<Produk> get produkAktif {
    return _semuaProduk.where((p) => p.aktif).toList();
  }

  void setKataKunci(String nilai) {
    _kataKunci = nilai;
    notifyListeners();
  }

  void setFilterStatus(FilterStatusProduk filter) {
    _filterStatus = filter;
    notifyListeners();
  }

  Future<void> muatProduk() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _semuaProduk = await _produkDb.ambilSemuaProduk();
      _stokMenipis = await _produkDb.ambilStokMenipis();
    } catch (e) {
      _errorMessage = 'Gagal memuat data produk. Silakan coba lagi.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<List<Restok>> ambilRiwayatRestok(int idProduk) {
    return _produkDb.ambilRiwayatRestok(idProduk);
  }

  String? validasiProduk({
    required String nama,
    required int? hargaModal,
    required int? hargaJual,
    required int? stok,
    required int? stokMinimum,
  }) {
    if (nama.trim().isEmpty) {
      return 'Nama produk tidak boleh kosong.';
    }
    if (hargaModal == null || hargaModal < 0) {
      return 'Harga modal harus berupa angka 0 atau lebih.';
    }
    if (hargaJual == null || hargaJual < 0) {
      return 'Harga jual harus berupa angka 0 atau lebih.';
    }
    if (stok == null || stok < 0) {
      return 'Stok tidak boleh negatif.';
    }
    if (stokMinimum == null || stokMinimum < 0) {
      return 'Stok minimum tidak boleh negatif.';
    }
    return null;
  }

  Future<String?> tambahProduk({
    required String nama,
    required int hargaModal,
    required int hargaJual,
    required int stokAwal,
    required int stokMinimum,
  }) async {
    final pesanError = validasiProduk(
      nama: nama,
      hargaModal: hargaModal,
      hargaJual: hargaJual,
      stok: stokAwal,
      stokMinimum: stokMinimum,
    );
    if (pesanError != null) return pesanError;

    try {
      final produkBaru = Produk(
        nama: nama.trim(),
        hargaModal: hargaModal,
        hargaJual: hargaJual,
        stok: stokAwal,
        stokMinimum: stokMinimum,
        aktif: true,
      );
      await _produkDb.tambahProduk(produkBaru);
      await muatProduk();
      return null;
    } catch (e) {
      return 'Gagal menyimpan produk baru.';
    }
  }

  Future<String?> ubahProduk(Produk produk) async {
    final pesanError = validasiProduk(
      nama: produk.nama,
      hargaModal: produk.hargaModal,
      hargaJual: produk.hargaJual,
      stok: produk.stok,
      stokMinimum: produk.stokMinimum,
    );
    if (pesanError != null) return pesanError;

    try {
      await _produkDb.ubahProduk(produk.copyWith(nama: produk.nama.trim()));
      await muatProduk();
      return null;
    } catch (e) {
      return 'Gagal memperbarui data produk.';
    }
  }

  Future<String?> ubahStatusAktif(int idProduk, bool aktif) async {
    try {
      await _produkDb.ubahStatusAktif(idProduk, aktif);
      await muatProduk();
      return null;
    } catch (e) {
      return 'Gagal mengubah status produk.';
    }
  }

  /// Menghapus produk (Delete CRUD). Ditolak jika sudah pernah dipakai di transaksi/restok.
  Future<String?> hapusProduk(int idProduk) async {
    try {
      await _produkDb.hapusProduk(idProduk);
      await muatProduk();
      return null;
    } catch (e) {
      return 'Produk tidak bisa dihapus karena sudah memiliki riwayat transaksi/restok. Gunakan Nonaktifkan saja.';
    }
  }

  Future<String?> restokProduk({
    required int idProduk,
    required int jumlahMasuk,
    required int hargaModalBaru,
  }) async {
    if (jumlahMasuk <= 0) {
      return 'Jumlah restok harus lebih dari 0.';
    }
    if (hargaModalBaru < 0) {
      return 'Harga modal tidak boleh negatif.';
    }

    try {
      await _produkDb.restokProduk(
        idProduk: idProduk,
        jumlahMasuk: jumlahMasuk,
        hargaModalBaru: hargaModalBaru,
        tanggal: Formatters.toDbString(DateTime.now()),
      );
      await muatProduk();
      return null;
    } catch (e) {
      return 'Gagal menyimpan data restok.';
    }
  }
}
