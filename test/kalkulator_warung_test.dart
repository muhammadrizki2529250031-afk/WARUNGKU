import 'package:flutter_test/flutter_test.dart';
import 'package:warungku/utils/kalkulator_warung.dart';

void main() {
  group('KalkulatorWarung Unit Tests', () {
    test('hitungSubtotal menghitung harga_jual x jumlah dengan benar', () {
      expect(KalkulatorWarung.hitungSubtotal(3500, 3), 10500);
      expect(KalkulatorWarung.hitungSubtotal(15000, 0), 0);
      expect(KalkulatorWarung.hitungSubtotal(-1000, 2), 0);
    });

    test('hitungKembalian menghitung selisih uang diterima dan total', () {
      expect(KalkulatorWarung.hitungKembalian(50000, 32500), 17500);
      expect(KalkulatorWarung.hitungKembalian(20000, 20000), 0);
      expect(KalkulatorWarung.hitungKembalian(10000, 15000), -5000);
    });

    test('hitungLabaKotor menghitung omzet dikurangi modal barang terjual', () {
      expect(KalkulatorWarung.hitungLabaKotor(150000, 110000), 40000);
      expect(KalkulatorWarung.hitungLabaKotor(50000, 60000), -10000);
    });

    test('hitungSisaKasbon menghitung sisa utang dan tidak kurang dari 0', () {
      expect(KalkulatorWarung.hitungSisaKasbon(75000, 25000), 50000);
      expect(KalkulatorWarung.hitungSisaKasbon(50000, 50000), 0);
      expect(KalkulatorWarung.hitungSisaKasbon(40000, 60000), 0);
    });
  });
}
