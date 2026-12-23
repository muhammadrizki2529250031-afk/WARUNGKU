import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../database/laporan_db.dart';
import '../models/laporan.dart';
import '../models/produk.dart';
import '../providers/kasbon_provider.dart';
import '../providers/laporan_provider.dart';
import '../providers/pengaturan_provider.dart';
import '../providers/produk_provider.dart';
import '../utils/formatters.dart';
import '../widgets/restok_dialog.dart';
import '../widgets/status_tampilan.dart';
import 'pengaturan_screen.dart';
import 'riwayat_screen.dart';

/// Halaman Beranda: profil warung, ringkasan hari ini, daftar stok menipis,
/// tombol besar Transaksi Baru, akses Riwayat, dan Pengaturan.
class BerandaScreen extends StatefulWidget {
  final VoidCallback onBukaKasir;

  const BerandaScreen({super.key, required this.onBukaKasir});

  @override
  State<BerandaScreen> createState() => _BerandaScreenState();
}

class _BerandaScreenState extends State<BerandaScreen> {
  final LaporanDb _laporanDb = LaporanDb();
  RingkasanLaporan _ringkasanHariIni = const RingkasanLaporan();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _muatBeranda();
    });
  }

  Future<void> _muatBeranda() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final sekarang = DateTime.now();
      final awalHari = DateTime(sekarang.year, sekarang.month, sekarang.day);
      final akhirHari =
          DateTime(sekarang.year, sekarang.month, sekarang.day, 23, 59, 59);

      final hasil = await _laporanDb.ambilRingkasanLaporan(
        Formatters.toDbString(awalHari),
        Formatters.toDbString(akhirHari),
      );

      if (!mounted) return;
      setState(() {
        _ringkasanHariIni = hasil;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat ringkasan beranda.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _muatSemua() async {
    await Future.wait([
      _muatBeranda(),
      context.read<PengaturanProvider>().muatPengaturan(),
      context.read<ProdukProvider>().muatProduk(),
      context.read<KasbonProvider>().muatKasbon(),
    ]);
  }

  Future<void> _bukaRestokCepat(Produk produk) async {
    final berhasil = await showDialog<bool>(
      context: context,
      builder: (_) => RestokDialog(produk: produk),
    );
    if (berhasil == true && mounted) {
      await context.read<LaporanProvider>().muatLaporan();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Stok ${produk.nama} berhasil ditambahkan.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pengaturan = context.watch<PengaturanProvider>().data;
    final produkProv = context.watch<ProdukProvider>();
    final kasbonProv = context.watch<KasbonProvider>();
    final stokMenipis = produkProv.stokMenipis;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              pengaturan.namaWarung,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              pengaturan.alamat.isNotEmpty
                  ? '${Formatters.formatTanggal(DateTime.now())} • ${pengaturan.alamat}'
                  : Formatters.formatTanggal(DateTime.now()),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Riwayat Transaksi',
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const RiwayatScreen()),
              );
            },
          ),
          IconButton(
            tooltip: 'Pengaturan & Backup',
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PengaturanScreen()),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const StatusLoading(pesan: 'Memuat ringkasan warung...')
          : _errorMessage != null
              ? StatusError(pesan: _errorMessage!, onCobaLagi: _muatSemua)
              : RefreshIndicator(
                  onRefresh: _muatSemua,
                  child: ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      SizedBox(
                        height: 54,
                        child: ElevatedButton.icon(
                          onPressed: widget.onBukaKasir,
                          icon: const Icon(Icons.point_of_sale, size: 24),
                          label: const Text(
                            'Transaksi Baru',
                            style: TextStyle(fontSize: 17),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const RiwayatScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.receipt_long),
                        label: const Text('Lihat Riwayat Transaksi'),
                      ),
                      const SizedBox(height: 16),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1.45,
                        children: [
                          _KartuRingkasan(
                            judul: 'Omzet Hari Ini',
                            nilai: Formatters.formatRupiah(
                              _ringkasanHariIni.omzet,
                            ),
                            ikon: Icons.trending_up,
                            warna: Colors.green,
                          ),
                          _KartuRingkasan(
                            judul: 'Laba Kotor Hari Ini',
                            nilai: Formatters.formatRupiah(
                              _ringkasanHariIni.labaKotor,
                            ),
                            ikon: Icons.account_balance_wallet_outlined,
                            warna: Colors.teal,
                          ),
                          _KartuRingkasan(
                            judul: 'Transaksi Hari Ini',
                            nilai: '${_ringkasanHariIni.jumlahTransaksi}',
                            ikon: Icons.shopping_bag_outlined,
                            warna: Colors.blue,
                          ),
                          _KartuRingkasan(
                            judul: 'Total Kasbon Aktif',
                            nilai: Formatters.formatRupiah(
                              kasbonProv.totalKasbonBelumLunas,
                            ),
                            ikon: Icons.person_outline,
                            warna: Colors.orange,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Nilai Modal Stok di Rak',
                                style: TextStyle(fontSize: 14),
                              ),
                              Text(
                                Formatters.formatRupiah(
                                  produkProv.totalNilaiModalStok,
                                ),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1B8E3E),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Stok Menipis (Ketuk untuk Restok)',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${stokMenipis.length} item',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (stokMenipis.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                const Icon(Icons.check_circle,
                                    color: Colors.green),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    produkProv.semuaProduk.isEmpty
                                        ? 'Belum ada barang. Masuk ke menu Produk untuk mulai mengisi stok warung.'
                                        : 'Semua stok barang masih aman.',
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        ...stokMenipis.map((p) {
                          final habis = p.stok == 0;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: habis
                                    ? Colors.red.shade100
                                    : Colors.orange.shade100,
                                child: Icon(
                                  Icons.warning_amber_rounded,
                                  color: habis ? Colors.red : Colors.orange,
                                ),
                              ),
                              title: Text(
                                p.nama,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                'Sisa stok: ${p.stok} (Min: ${p.stokMinimum})',
                              ),
                              trailing: const Text(
                                'Restok',
                                style: TextStyle(
                                  color: Color(0xFF1B8E3E),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              onTap: () => _bukaRestokCepat(p),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
    );
  }
}

class _KartuRingkasan extends StatelessWidget {
  final String judul;
  final String nilai;
  final IconData ikon;
  final Color warna;

  const _KartuRingkasan({
    required this.judul,
    required this.nilai,
    required this.ikon,
    required this.warna,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(ikon, size: 20, color: warna),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    judul,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ),
              ],
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                nilai,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
