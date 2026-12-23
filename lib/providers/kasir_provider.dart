import 'package:flutter/foundation.dart';
import '../database/penjualan_db.dart';
import '../models/keranjang_item.dart';
import '../models/penjualan.dart';
import '../models/produk.dart';
import '../utils/formatters.dart';
import '../utils/kalkulator_warung.dart';

/// Mengelola keranjang belanja kasir dan proses penyimpanan transaksi.
class KasirProvider extends ChangeNotifier {
  final PenjualanDb _penjualanDb = PenjualanDb();

  final List<KeranjangItem> _keranjang = [];
  String _kataKunci = '';
  bool _sedangMenyimpan = false;

  List<KeranjangItem> get keranjang => List.unmodifiable(_keranjang);
  String get kataKunci => _kataKunci;
  bool get sedangMenyimpan => _sedangMenyimpan;

  int get totalItem => _keranjang.fold(0, (sum, item) => sum + item.jumlah);

  int get totalBelanja =>
      _keranjang.fold(0, (sum, item) => sum + item.subtotal);

  void setKataKunci(String nilai) {
    _kataKunci = nilai;
    notifyListeners();
  }

  /// Mengambil jumlah item tertentu yang sedang ada di keranjang.
  int jumlahDiKeranjang(int idProduk) {
    final index = _keranjang.indexWhere((e) => e.produk.id == idProduk);
    return index == -1 ? 0 : _keranjang[index].jumlah;
  }

  /// Menambah produk ke keranjang; jika sudah ada, jumlah bertambah 1.
  /// Mengembalikan pesan error jika stok habis atau melebihi stok.
  String? tambahKeKeranjang(Produk produk) {
    if (!produk.aktif || produk.stok <= 0) {
      return 'Stok ${produk.nama} sedang habis.';
    }

    final index = _keranjang.indexWhere((e) => e.produk.id == produk.id);
    if (index == -1) {
      _keranjang.add(KeranjangItem(produk: produk, jumlah: 1));
    } else {
      if (_keranjang[index].jumlah + 1 > produk.stok) {
        return 'Jumlah ${produk.nama} melebihi sisa stok (${produk.stok}).';
      }
      _keranjang[index].jumlah += 1;
    }

    notifyListeners();
    return null;
  }

  /// Mengubah jumlah item di keranjang. Jika jumlahBaru <= 0, item dihapus.
  String? ubahJumlah(int idProduk, int jumlahBaru) {
    final index = _keranjang.indexWhere((e) => e.produk.id == idProduk);
    if (index == -1) return null;

    if (jumlahBaru <= 0) {
      _keranjang.removeAt(index);
      notifyListeners();
      return null;
    }

    final stokTersedia = _keranjang[index].produk.stok;
    if (jumlahBaru > stokTersedia) {
      return 'Jumlah melebihi sisa stok ($stokTersedia).';
    }

    _keranjang[index].jumlah = jumlahBaru;
    notifyListeners();
    return null;
  }

  /// Mengatur jumlah dari input ketik manual (menolak 0 dan angka negatif).
  String? aturJumlahDariKetik(int idProduk, int? jumlahBaru) {
    if (jumlahBaru == null || jumlahBaru <= 0) {
      return 'Jumlah barang harus lebih dari 0.';
    }
    return ubahJumlah(idProduk, jumlahBaru);
  }

  void hapusDariKeranjang(int idProduk) {
    _keranjang.removeWhere((e) => e.produk.id == idProduk);
    notifyListeners();
  }

  void kosongkanKeranjang() {
    _keranjang.clear();
    notifyListeners();
  }

  /// Menyimpan transaksi Tunai atau Kasbon ke database.
  Future<({int? idPenjualan, String? error})> simpanTransaksi({
    required String metode,
    int uangDiterima = 0,
    int? idPelanggan,
  }) async {
    if (_sedangMenyimpan) {
      return (idPenjualan: null, error: 'Transaksi sedang diproses.');
    }
    if (_keranjang.isEmpty) {
      return (idPenjualan: null, error: 'Keranjang belanja masih kosong.');
    }

    final total = totalBelanja;
    int kembalian = 0;
    int uangMasuk = 0;

    if (metode == 'tunai') {
      if (uangDiterima < 0) {
        return (idPenjualan: null, error: 'Uang diterima tidak boleh negatif.');
      }
      if (uangDiterima < total) {
        return (idPenjualan: null, error: 'Uang diterima masih kurang.');
      }
      uangMasuk = uangDiterima;
      kembalian = KalkulatorWarung.hitungKembalian(uangDiterima, total);
    } else if (metode == 'kasbon') {
      if (idPelanggan == null) {
        return (idPenjualan: null, error: 'Silakan pilih pelanggan kasbon.');
      }
      uangMasuk = 0;
      kembalian = 0;
    } else {
      return (idPenjualan: null, error: 'Metode pembayaran tidak valid.');
    }

    _sedangMenyimpan = true;
    notifyListeners();

    try {
      final penjualan = Penjualan(
        tanggal: Formatters.toDbString(DateTime.now()),
        total: total,
        metode: metode,
        uangDiterima: uangMasuk,
        kembalian: kembalian,
        idPelanggan: metode == 'kasbon' ? idPelanggan : null,
      );

      final idBaru = await _penjualanDb.simpanTransaksi(
        penjualan: penjualan,
        items: List<KeranjangItem>.from(_keranjang),
      );

      _keranjang.clear();
      return (idPenjualan: idBaru, error: null);
    } catch (e) {
      final pesan = e.toString().replaceFirst('Exception: ', '');
      return (
        idPenjualan: null,
        error: pesan.isEmpty ? 'Gagal menyimpan transaksi.' : pesan,
      );
    } finally {
      _sedangMenyimpan = false;
      notifyListeners();
    }
  }
}
