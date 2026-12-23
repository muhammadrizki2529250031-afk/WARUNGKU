import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/riwayat_provider.dart';
import '../utils/formatters.dart';
import '../widgets/status_tampilan.dart';
import 'struk_screen.dart';

/// Halaman daftar riwayat transaksi (terbaru di atas) dengan filter tanggal.
class RiwayatScreen extends StatefulWidget {
  const RiwayatScreen({super.key});

  @override
  State<RiwayatScreen> createState() => _RiwayatScreenState();
}

class _RiwayatScreenState extends State<RiwayatScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RiwayatProvider>().muatRiwayat();
    });
  }

  Future<void> _pilihTanggal() async {
    final provider = context.read<RiwayatProvider>();
    final hasil = await showDatePicker(
      context: context,
      initialDate: provider.tanggalFilter ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (hasil != null && mounted) {
      await provider.muatRiwayat(tanggal: hasil);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RiwayatProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Transaksi'),
        actions: [
          if (provider.tanggalFilter != null)
            IconButton(
              tooltip: 'Tampilkan Semua Tanggal',
              icon: const Icon(Icons.filter_alt_off),
              onPressed: () => provider.muatRiwayat(tanggal: null),
            ),
          IconButton(
            tooltip: 'Filter Tanggal',
            icon: const Icon(Icons.calendar_month),
            onPressed: _pilihTanggal,
          ),
        ],
      ),
      body: Column(
        children: [
          if (provider.tanggalFilter != null)
            Container(
              width: double.infinity,
              color: Colors.green.shade50,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Tanggal: ${Formatters.formatTanggal(provider.tanggalFilter!)}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  TextButton(
                    onPressed: () => provider.muatRiwayat(tanggal: null),
                    child: const Text('Reset'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _buildKonten(provider),
          ),
        ],
      ),
    );
  }

  Widget _buildKonten(RiwayatProvider provider) {
    if (provider.isLoading) {
      return const StatusLoading(pesan: 'Memuat riwayat transaksi...');
    }
    if (provider.errorMessage != null) {
      return StatusError(
        pesan: provider.errorMessage!,
        onCobaLagi: () =>
            provider.muatRiwayat(tanggal: provider.tanggalFilter),
      );
    }
    if (provider.daftarTransaksi.isEmpty) {
      return const StatusKosong(
        ikon: Icons.receipt_long_outlined,
        judul: 'Belum ada transaksi',
        subjudul: 'Transaksi yang sudah disimpan akan muncul di sini.',
      );
    }

    return RefreshIndicator(
      onRefresh: () => provider.muatRiwayat(tanggal: provider.tanggalFilter),
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: provider.daftarTransaksi.length,
        itemBuilder: (context, index) {
          final t = provider.daftarTransaksi[index];
          final tanggal = Formatters.parseTanggalDb(t.tanggal);
          final isTunai = t.metode == 'tunai';

          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              leading: CircleAvatar(
                backgroundColor:
                    isTunai ? Colors.green.shade100 : Colors.orange.shade100,
                child: Icon(
                  isTunai ? Icons.payments_outlined : Icons.person_outline,
                  color: isTunai ? Colors.green.shade800 : Colors.orange.shade800,
                ),
              ),
              title: Text(
                'Transaksi #${t.id.toString().padLeft(4, '0')} • ${Formatters.formatRupiah(t.total)}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '${Formatters.formatTanggalWaktu(tanggal)}\n'
                  '${isTunai ? 'Tunai' : 'Kasbon: ${t.namaPelanggan ?? '-'}'}',
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => StrukScreen(idPenjualan: t.id!),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
