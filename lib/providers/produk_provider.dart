import 'package:flutter/foundation.dart';
import '../database/produk_db.dart';
import '../models/produk.dart';
import '../utils/formatters.dart';

/// Mengelola state daftar produk, pencarian, validasi, dan aksi restok.
class ProdukProvider extends ChangeNotifier {
  final ProdukDb _produkDb = ProdukDb();

  List<Produk> _semuaProduk = [];
  List<Produk> _stokMenipis = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _kataKunci = '';

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get kataKunci => _kataKunci;
  List<Produk> get semuaProduk => _semuaProduk;
  List<Produk> get stokMenipis => _stokMenipis;

  List<Produk> get produkTerfilter {
    if (_kataKunci.trim().isEmpty) return _semuaProduk;
    final query = _kataKunci.toLowerCase();
    return _semuaProduk
        .where((p) => p.nama.toLowerCase().contains(query))
        .toList();
  }

  List<Produk> get produkAktif {
    return _semuaProduk.where((p) => p.aktif).toList();
  }

  void setKataKunci(String nilai) {
    _kataKunci = nilai;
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
