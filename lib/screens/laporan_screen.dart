import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/laporan.dart';
import '../providers/laporan_provider.dart';
import '../providers/pengaturan_provider.dart';
import '../utils/formatters.dart';
import '../widgets/status_tampilan.dart';

/// Halaman laporan keuangan warung: filter periode, ringkasan omzet/laba/kas,
/// grafik batang omzet 7 hari terakhir, salin ringkasan, dan 5 produk terlaris.
class LaporanScreen extends StatefulWidget {
  const LaporanScreen({super.key});

  @override
  State<LaporanScreen> createState() => _LaporanScreenState();
}

class _LaporanScreenState extends State<LaporanScreen> {
  Future<void> _pilihRentangTanggal() async {
    final provider = context.read<LaporanProvider>();
    final hasil = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: DateTimeRange(
        start: provider.tanggalMulai,
        end: provider.tanggalSelesai,
      ),
    );

    if (hasil != null && mounted) {
      await provider.pilihPeriode(
        FilterPeriodeLaporan.rentangTanggal,
        mulaiKustom: hasil.start,
        selesaiKustom: hasil.end,
      );
    }
  }

  Future<void> _salinRingkasan(LaporanProvider provider) async {
    final namaWarung = context.read<PengaturanProvider>().data.namaWarung;
    final r = provider.ringkasan;
    final buf = StringBuffer()
      ..writeln('*LAPORAN $namaWarung*')
      ..writeln(
        'Periode: ${Formatters.formatTanggal(provider.tanggalMulai)} - ${Formatters.formatTanggal(provider.tanggalSelesai)}',
      )
      ..writeln('------------------------------')
      ..writeln('Transaksi: ${r.jumlahTransaksi}')
      ..writeln('Omzet: ${Formatters.formatRupiah(r.omzet)}')
      ..writeln('Modal Terjual: ${Formatters.formatRupiah(r.modalTerjual)}')
      ..writeln('Laba Kotor: ${Formatters.formatRupiah(r.labaKotor)}')
      ..writeln('Penjualan Tunai: ${Formatters.formatRupiah(r.penjualanTunai)}')
      ..writeln('Kasbon Baru: ${Formatters.formatRupiah(r.kasbonBaru)}')
      ..writeln('Bayar Kasbon: ${Formatters.formatRupiah(r.pembayaranKasbon)}')
      ..writeln('Total Uang Diterima: ${Formatters.formatRupiah(r.uangDiterima)}');

    await Clipboard.setData(ClipboardData(text: buf.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ringkasan laporan disalin ke Clipboard.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LaporanProvider>();
    final r = provider.ringkasan;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Warung'),
        actions: [
          IconButton(
            tooltip: 'Salin Ringkasan Laporan',
            icon: const Icon(Icons.copy),
            onPressed: () => _salinRingkasan(provider),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _ChipPeriode(
                        label: 'Hari Ini',
                        terpilih:
                            provider.periode == FilterPeriodeLaporan.hariIni,
                        onTap: () =>
                            provider.pilihPeriode(FilterPeriodeLaporan.hariIni),
                      ),
                      const SizedBox(width: 8),
                      _ChipPeriode(
                        label: '7 Hari',
                        terpilih:
                            provider.periode == FilterPeriodeLaporan.tujuhHari,
                        onTap: () => provider
                            .pilihPeriode(FilterPeriodeLaporan.tujuhHari),
                      ),
                      const SizedBox(width: 8),
                      _ChipPeriode(
                        label: 'Bulan Ini',
                        terpilih:
                            provider.periode == FilterPeriodeLaporan.bulanIni,
                        onTap: () => provider
                            .pilihPeriode(FilterPeriodeLaporan.bulanIni),
                      ),
                      const SizedBox(width: 8),
                      _ChipPeriode(
                        label: 'Rentang Tanggal',
                        terpilih: provider.periode ==
                            FilterPeriodeLaporan.rentangTanggal,
                        onTap: _pilihRentangTanggal,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Periode: ${Formatters.formatTanggal(provider.tanggalMulai)} - ${Formatters.formatTanggal(provider.tanggalSelesai)}',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _buildKonten(provider, r),
          ),
        ],
      ),
    );
  }

  Widget _buildKonten(LaporanProvider provider, RingkasanLaporan r) {
    if (provider.isLoading) {
      return const StatusLoading(pesan: 'Menghitung laporan...');
    }
    if (provider.errorMessage != null) {
      return StatusError(
        pesan: provider.errorMessage!,
        onCobaLagi: provider.muatLaporan,
      );
    }

    return RefreshIndicator(
      onRefresh: provider.muatLaporan,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ringkasan Penjualan & Laba',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const Divider(height: 20),
                  _BarisLaporan(
                    label: 'Omzet Penjualan (${r.jumlahTransaksi} transaksi)',
                    nilai: Formatters.formatRupiah(r.omzet),
                    tebal: true,
                  ),
                  _BarisLaporan(
                    label: 'Modal Barang Terjual',
                    nilai: Formatters.formatRupiah(r.modalTerjual),
                  ),
                  _BarisLaporan(
                    label: 'Laba Kotor',
                    nilai: Formatters.formatRupiah(r.labaKotor),
                    tebal: true,
                    warnaNilai:
                        r.labaKotor >= 0 ? Colors.green.shade800 : Colors.red,
                  ),
                  const Divider(height: 20),
                  _BarisLaporan(
                    label: 'Penjualan Tunai',
                    nilai: Formatters.formatRupiah(r.penjualanTunai),
                  ),
                  _BarisLaporan(
                    label: 'Kasbon Baru',
                    nilai: Formatters.formatRupiah(r.kasbonBaru),
                  ),
                  _BarisLaporan(
                    label: 'Pembayaran Kasbon',
                    nilai: Formatters.formatRupiah(r.pembayaranKasbon),
                  ),
                  const Divider(height: 20),
                  _BarisLaporan(
                    label: 'Total Uang Diterima',
                    nilai: Formatters.formatRupiah(r.uangDiterima),
                    tebal: true,
                    warnaNilai: Colors.green.shade800,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (provider.grafikTujuhHari.isNotEmpty) ...[
            const Text(
              'Grafik Omzet 7 Hari Terakhir',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _GrafikOmzetTujuhHari(data: provider.grafikTujuhHari),
            const SizedBox(height: 16),
          ],
          const Text(
            '5 Produk Terlaris',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (provider.produkTerlaris.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Belum ada penjualan pada periode ini.'),
              ),
            )
          else
            ...provider.produkTerlaris.asMap().entries.map((entry) {
              final nomor = entry.key + 1;
              final item = entry.value;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.green.shade100,
                    child: Text(
                      '$nomor',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade900,
                      ),
                    ),
                  ),
                  title: Text(
                    item.namaProduk,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text('Terjual: ${item.totalTerjual} pcs'),
                  trailing: Text(
                    Formatters.formatRupiah(item.totalOmzet),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _GrafikOmzetTujuhHari extends StatelessWidget {
  final List<OmzetHarian> data;

  const _GrafikOmzetTujuhHari({required this.data});

  @override
  Widget build(BuildContext context) {
    final maxOmzet = data.fold<int>(0, (m, e) => e.omzet > m ? e.omzet : m);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
        child: SizedBox(
          height: 150,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: data.map((item) {
              final rasio = maxOmzet == 0 ? 0.0 : item.omzet / maxOmzet;
              final tinggiBar = (rasio * 90).clamp(4.0, 90.0);
              final labelHari = DateFormat('dd/MM').format(item.tanggal);

              return Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      item.omzet >= 1000
                          ? '${(item.omzet / 1000).round()}rb'
                          : '${item.omzet}',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: 20,
                      height: tinggiBar,
                      decoration: BoxDecoration(
                        color: item.omzet > 0
                            ? const Color(0xFF1B8E3E)
                            : Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      labelHari,
                      style: const TextStyle(fontSize: 11),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

class _ChipPeriode extends StatelessWidget {
  final String label;
  final bool terpilih;
  final VoidCallback onTap;

  const _ChipPeriode({
    required this.label,
    required this.terpilih,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: terpilih,
      onSelected: (_) => onTap(),
    );
  }
}

class _BarisLaporan extends StatelessWidget {
  final String label;
  final String nilai;
  final bool tebal;
  final Color? warnaNilai;

  const _BarisLaporan({
    required this.label,
    required this.nilai,
    this.tebal = false,
    this.warnaNilai,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: tebal ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          Text(
            nilai,
            style: TextStyle(
              fontSize: 15,
              fontWeight: tebal ? FontWeight.bold : FontWeight.w600,
              color: warnaNilai,
            ),
          ),
        ],
      ),
    );
  }
}
