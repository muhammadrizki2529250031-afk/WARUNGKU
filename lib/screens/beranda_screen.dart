import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../database/laporan_db.dart';
import '../models/laporan.dart';
import '../models/produk.dart';
import '../providers/kasbon_provider.dart';
import '../providers/laporan_provider.dart';
import '../providers/pengaturan_provider.dart';
import '../providers/produk_provider.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/restok_dialog.dart';
import '../widgets/status_tampilan.dart';
import 'pengaturan_screen.dart';
import 'riwayat_screen.dart';

/// Halaman Beranda modern: Hero card omzet & laba hari ini,
/// aksi cepat sejajar, strip KPI ringkas, dan daftar stok menipis.
class BerandaScreen extends StatefulWidget {
  final VoidCallback onBukaKasir;
  final VoidCallback onBukaProduk;

  const BerandaScreen({
    super.key,
    required this.onBukaKasir,
    required this.onBukaProduk,
  });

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
      body: _isLoading
          ? const StatusLoading(pesan: 'Memuat ringkasan warung...')
          : _errorMessage != null
              ? StatusError(pesan: _errorMessage!, onCobaLagi: _muatSemua)
              : RefreshIndicator(
                  onRefresh: _muatSemua,
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      // Hero Header
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppTheme.warnaGelap,
                              AppTheme.warnaUtama,
                            ],
                          ),
                          borderRadius: BorderRadius.vertical(
                            bottom: Radius.circular(24),
                          ),
                        ),
                        child: SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            pengaturan.namaWarung,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 22,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: -0.4,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            pengaturan.alamat.isNotEmpty
                                                ? '${Formatters.formatTanggal(DateTime.now())} • ${pengaturan.alamat}'
                                                : Formatters.formatTanggal(
                                                    DateTime.now(),
                                                  ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    _HeaderIconButton(
                                      icon: Icons.history,
                                      tooltip: 'Riwayat Transaksi',
                                      onTap: () => Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => const RiwayatScreen(),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    _HeaderIconButton(
                                      icon: Icons.settings_outlined,
                                      tooltip: 'Pengaturan & Backup',
                                      onTap: () => Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const PengaturanScreen(),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.2),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Omzet Hari Ini',
                                              style: TextStyle(
                                                color: Colors.white70,
                                                fontSize: 13,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerLeft,
                                              child: Text(
                                                Formatters.formatRupiah(
                                                  _ringkasanHariIni.omzet,
                                                ),
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 26,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        width: 1,
                                        height: 44,
                                        color:
                                            Colors.white.withValues(alpha: 0.25),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Laba Kotor',
                                              style: TextStyle(
                                                color: Colors.white70,
                                                fontSize: 13,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerLeft,
                                              child: Text(
                                                Formatters.formatRupiah(
                                                  _ringkasanHariIni.labaKotor,
                                                ),
                                                style: const TextStyle(
                                                  color: Color(0xFFBBF7D0),
                                                  fontSize: 22,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Body Content
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Quick Action Row
                            Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: SizedBox(
                                    height: 52,
                                    child: ElevatedButton.icon(
                                      onPressed: widget.onBukaKasir,
                                      icon: const Icon(Icons.point_of_sale),
                                      label: const Text('Transaksi Baru'),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 2,
                                  child: SizedBox(
                                    height: 52,
                                    child: OutlinedButton.icon(
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const RiwayatScreen(),
                                          ),
                                        );
                                      },
                                      icon: const Icon(Icons.receipt_long),
                                      label: const Text('Riwayat'),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Compact KPI Strip (3 cards in 1 row)
                            Row(
                              children: [
                                Expanded(
                                  child: _MiniStatCard(
                                    label: 'Transaksi',
                                    nilai:
                                        '${_ringkasanHariIni.jumlahTransaksi}',
                                    warna: const Color(0xFF2563EB),
                                    ikon: Icons.shopping_bag_outlined,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _MiniStatCard(
                                    label: 'Kasbon Aktif',
                                    nilai: Formatters.formatRupiah(
                                      kasbonProv.totalKasbonBelumLunas,
                                    ),
                                    warna: const Color(0xFFD97706),
                                    ikon: Icons.person_outline,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _MiniStatCard(
                                    label: 'Aset Stok',
                                    nilai: Formatters.formatRupiah(
                                      produkProv.totalNilaiModalStok,
                                    ),
                                    warna: AppTheme.warnaUtama,
                                    ikon: Icons.inventory_2_outlined,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 22),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Perhatian Stok Menipis',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (stokMenipis.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEF3C7),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '${stokMenipis.length} barang',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFFB45309),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            if (produkProv.semuaProduk.isEmpty)
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Warung siap digunakan!',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'Belum ada barang dagangan. Mulai tambahkan stok barang warung Anda sekarang.',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: AppTheme.warnaTeksSekunder,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      ElevatedButton.icon(
                                        onPressed: widget.onBukaProduk,
                                        icon: const Icon(Icons.add),
                                        label: const Text('Input Barang Pertama'),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else if (stokMenipis.isEmpty)
                              const Card(
                                child: Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.check_circle,
                                        color: AppTheme.warnaUtama,
                                      ),
                                      SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          'Semua stok barang masih aman.',
                                          style: TextStyle(fontSize: 14),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else
                              ...stokMenipis.map((p) {
                                final habis = p.stok == 0;
                                final warnaAksen = habis
                                    ? const Color(0xFFDC2626)
                                    : const Color(0xFFD97706);

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Card(
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(14),
                                      onTap: () => _bukaRestokCepat(p),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 4,
                                              height: 36,
                                              decoration: BoxDecoration(
                                                color: warnaAksen,
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    p.nama,
                                                    style: const TextStyle(
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                  Text(
                                                    habis
                                                        ? 'Stok habis (Min: ${p.stokMinimum})'
                                                        : 'Sisa ${p.stok} (Min: ${p.stokMinimum})',
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      color: warnaAksen,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 8,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFDCFCE7),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: const Text(
                                                'Restok',
                                                style: TextStyle(
                                                  color: AppTheme.warnaUtama,
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  final String label;
  final String nilai;
  final Color warna;
  final IconData ikon;

  const _MiniStatCard({
    required this.label,
    required this.nilai,
    required this.warna,
    required this.ikon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(ikon, size: 18, color: warna),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.warnaTeksSekunder,
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                nilai,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
