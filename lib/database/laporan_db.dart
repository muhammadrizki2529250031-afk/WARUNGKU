import '../models/laporan.dart';
import '../utils/formatters.dart';
import '../utils/kalkulator_warung.dart';
import 'supabase_service.dart';

/// Kumpulan query online (Supabase) untuk laporan keuangan, grafik 7 hari, dan 5 produk terlaris.
class LaporanDb {
  final _db = SupabaseService.client;

  Future<RingkasanLaporan> ambilRingkasanLaporan(
    String tanggalMulai,
    String tanggalSelesai,
  ) async {
    final penjualanRows = await _db
        .from('penjualan')
        .select('total, metode, item_penjualan(harga_modal, jumlah)')
        .gte('tanggal', tanggalMulai)
        .lte('tanggal', tanggalSelesai);

    final bayarKasbonRows = await _db
        .from('bayar_kasbon')
        .select('nominal')
        .gte('tanggal', tanggalMulai)
        .lte('tanggal', tanggalSelesai);

    int omzet = 0;
    int penjualanTunai = 0;
    int kasbonBaru = 0;
    int modalTerjual = 0;
    final listPenjualan = penjualanRows as List;

    for (final raw in listPenjualan) {
      final total = (raw['total'] as num).toInt();
      final metode = raw['metode'] as String;
      omzet += total;
      if (metode == 'tunai') {
        penjualanTunai += total;
      } else if (metode == 'kasbon') {
        kasbonBaru += total;
      }

      final items = raw['item_penjualan'];
      if (items is List) {
        for (final item in items) {
          final modal = (item['harga_modal'] as num).toInt();
          final jumlah = (item['jumlah'] as num).toInt();
          modalTerjual += modal * jumlah;
        }
      }
    }

    int pembayaranKasbon = 0;
    for (final raw in (bayarKasbonRows as List)) {
      pembayaranKasbon += (raw['nominal'] as num).toInt();
    }

    final labaKotor = KalkulatorWarung.hitungLabaKotor(omzet, modalTerjual);
    final uangDiterima = penjualanTunai + pembayaranKasbon;

    return RingkasanLaporan(
      omzet: omzet,
      modalTerjual: modalTerjual,
      labaKotor: labaKotor,
      penjualanTunai: penjualanTunai,
      kasbonBaru: kasbonBaru,
      pembayaranKasbon: pembayaranKasbon,
      uangDiterima: uangDiterima,
      jumlahTransaksi: listPenjualan.length,
    );
  }

  Future<List<ProdukTerlaris>> ambilLimaProdukTerlaris(
    String tanggalMulai,
    String tanggalSelesai,
  ) async {
    final penjualanRows = await _db
        .from('penjualan')
        .select('item_penjualan(id_produk, nama_produk, jumlah, harga_jual)')
        .gte('tanggal', tanggalMulai)
        .lte('tanggal', tanggalSelesai);

    final rekap = <String, ({String nama, int qty, int omzet})>{};

    for (final p in (penjualanRows as List)) {
      final items = p['item_penjualan'];
      if (items is List) {
        for (final item in items) {
          final idProduk = (item['id_produk'] as num).toInt();
          final nama = item['nama_produk'] as String;
          final jumlah = (item['jumlah'] as num).toInt();
          final hargaJual = (item['harga_jual'] as num).toInt();
          final key = '$idProduk|$nama';

          final lama = rekap[key];
          rekap[key] = (
            nama: nama,
            qty: (lama?.qty ?? 0) + jumlah,
            omzet: (lama?.omzet ?? 0) + (hargaJual * jumlah),
          );
        }
      }
    }

    final list = rekap.values
        .map(
          (e) => ProdukTerlaris(
            namaProduk: e.nama,
            totalTerjual: e.qty,
            totalOmzet: e.omzet,
          ),
        )
        .toList();

    list.sort((a, b) {
      final cmp = b.totalTerjual.compareTo(a.totalTerjual);
      return cmp != 0 ? cmp : b.totalOmzet.compareTo(a.totalOmzet);
    });

    return list.take(5).toList();
  }

  Future<List<OmzetHarian>> ambilGrafikTujuhHari() async {
    final sekarang = DateTime.now();
    final tujuhHariLalu = sekarang.subtract(const Duration(days: 6));
    final awalRange =
        DateTime(tujuhHariLalu.year, tujuhHariLalu.month, tujuhHariLalu.day);
    final akhirRange =
        DateTime(sekarang.year, sekarang.month, sekarang.day, 23, 59, 59, 999);

    final rows = await _db
        .from('penjualan')
        .select('tanggal, total')
        .gte('tanggal', Formatters.toDbString(awalRange))
        .lte('tanggal', Formatters.toDbString(akhirRange));

    final perHari = <String, int>{};
    for (final raw in (rows as List)) {
      final dt = Formatters.parseTanggalDb(raw['tanggal'] as String);
      final key = '${dt.year}-${dt.month}-${dt.day}';
      perHari[key] = (perHari[key] ?? 0) + (raw['total'] as num).toInt();
    }

    final hasil = <OmzetHarian>[];
    for (int i = 6; i >= 0; i--) {
      final hari = sekarang.subtract(Duration(days: i));
      final awal = DateTime(hari.year, hari.month, hari.day);
      final key = '${awal.year}-${awal.month}-${awal.day}';
      hasil.add(OmzetHarian(tanggal: awal, omzet: perHari[key] ?? 0));
    }
    return hasil;
  }
}
