import '../utils/kalkulator_warung.dart';
import 'produk.dart';

/// Item sementara yang berada di keranjang kasir sebelum transaksi disimpan.
class KeranjangItem {
  final Produk produk;
  int jumlah;

  KeranjangItem({
    required this.produk,
    this.jumlah = 1,
  });

  int get subtotal =>
      KalkulatorWarung.hitungSubtotal(produk.hargaJual, jumlah);
}
