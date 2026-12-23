import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/item_penjualan.dart';
import '../models/penjualan.dart';
import '../providers/riwayat_provider.dart';
import '../utils/formatters.dart';
import '../widgets/status_tampilan.dart';

/// Halaman Struk transaksi yang menampilkan detail lengkap belanja.
class StrukScreen extends StatefulWidget {
  final int idPenjualan;

  const StrukScreen({super.key, required this.idPenjualan});

  @override
  State<StrukScreen> createState() => _StrukScreenState();
}

class _StrukScreenState extends State<StrukScreen> {
  late Future<({Penjualan penjualan, List<ItemPenjualan> items})> _futureDetail;

  @override
  void initState() {
    super.initState();
    _muatDetail();
  }

  void _muatDetail() {
    _futureDetail =
        context.read<RiwayatProvider>().ambilDetail(widget.idPenjualan);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Struk Transaksi'),
      ),
      body: FutureBuilder<({Penjualan penjualan, List<ItemPenjualan> items})>(
        future: _futureDetail,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const StatusLoading(pesan: 'Menyiapkan struk...');
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return StatusError(
              pesan: 'Gagal memuat struk transaksi.',
              onCobaLagi: () => setState(_muatDetail),
            );
          }

          final penjualan = snapshot.data!.penjualan;
          final items = snapshot.data!.items;
          final tanggal = Formatters.parseTanggalDb(penjualan.tanggal);
          final noTransaksi = '#${penjualan.id.toString().padLeft(4, '0')}';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'WARUNGKU',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'No. Transaksi: $noTransaksi',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 14),
                        ),
                        Text(
                          Formatters.formatTanggalWaktu(tanggal),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const Divider(height: 28, thickness: 1),
                        ...items.map((item) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.namaProduk,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        '${item.jumlah} x ${Formatters.formatRupiah(item.hargaJual)}',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.grey.shade700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  Formatters.formatRupiah(item.subtotal),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                        const Divider(height: 24, thickness: 1),
                        _BarisStruk(
                          label: 'Total Belanja',
                          nilai: Formatters.formatRupiah(penjualan.total),
                          tebal: true,
                          ukuran: 18,
                        ),
                        const SizedBox(height: 8),
                        _BarisStruk(
                          label: 'Metode Bayar',
                          nilai: penjualan.metode == 'tunai'
                              ? 'Tunai'
                              : 'Kasbon',
                        ),
                        if (penjualan.metode == 'tunai') ...[
                          const SizedBox(height: 6),
                          _BarisStruk(
                            label: 'Uang Diterima',
                            nilai: Formatters.formatRupiah(
                              penjualan.uangDiterima,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _BarisStruk(
                            label: 'Kembalian',
                            nilai: Formatters.formatRupiah(penjualan.kembalian),
                            tebal: true,
                          ),
                        ] else ...[
                          const SizedBox(height: 6),
                          _BarisStruk(
                            label: 'Nama Pengutang',
                            nilai: penjualan.namaPelanggan ?? '-',
                            tebal: true,
                          ),
                        ],
                        const Divider(height: 28, thickness: 1),
                        const Text(
                          'Terima kasih telah berbelanja!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.check),
                  label: const Text('Selesai'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _BarisStruk extends StatelessWidget {
  final String label;
  final String nilai;
  final bool tebal;
  final double ukuran;

  const _BarisStruk({
    required this.label,
    required this.nilai,
    this.tebal = false,
    this.ukuran = 15,
  });

  @override
  Widget build(BuildContext context) {
    final gaya = TextStyle(
      fontSize: ukuran,
      fontWeight: tebal ? FontWeight.bold : FontWeight.normal,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: gaya),
        Text(nilai, style: gaya),
      ],
    );
  }
}
