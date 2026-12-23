import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/kasbon_provider.dart';
import '../utils/formatters.dart';
import '../widgets/status_tampilan.dart';
import '../widgets/tambah_pelanggan_dialog.dart';
import 'detail_kasbon_screen.dart';

/// Halaman daftar pelanggan dan sisa kasbon (diurutkan dari utang terbesar).
class KasbonScreen extends StatefulWidget {
  const KasbonScreen({super.key});

  @override
  State<KasbonScreen> createState() => _KasbonScreenState();
}

class _KasbonScreenState extends State<KasbonScreen> {
  final _cariController = TextEditingController();

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  Future<void> _tambahPelanggan() async {
    await showDialog<int>(
      context: context,
      builder: (_) => const TambahPelangganDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KasbonProvider>();
    final daftar = provider.kasbonTerfilter;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catatan Kasbon'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: _tambahPelanggan,
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: const Text('Pelanggan'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Column(
              children: [
                TextField(
                  controller: _cariController,
                  onChanged: provider.setKataKunci,
                  decoration: InputDecoration(
                    hintText: 'Cari nama pelanggan...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: provider.kataKunci.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _cariController.clear();
                              provider.setKataKunci('');
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: Text('Semua (${provider.semuaKasbon.length})'),
                        selected:
                            provider.filterStatus == FilterStatusKasbon.semua,
                        onSelected: (_) =>
                            provider.setFilterStatus(FilterStatusKasbon.semua),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Belum Lunas'),
                        selected: provider.filterStatus ==
                            FilterStatusKasbon.belumLunas,
                        onSelected: (_) => provider
                            .setFilterStatus(FilterStatusKasbon.belumLunas),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Sudah Lunas'),
                        selected:
                            provider.filterStatus == FilterStatusKasbon.lunas,
                        onSelected: (_) =>
                            provider.setFilterStatus(FilterStatusKasbon.lunas),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _buildKonten(provider, daftar),
          ),
        ],
      ),
    );
  }

  Widget _buildKonten(KasbonProvider provider, List daftar) {
    if (provider.isLoading) {
      return const StatusLoading(pesan: 'Memuat data kasbon...');
    }
    if (provider.errorMessage != null) {
      return StatusError(
        pesan: provider.errorMessage!,
        onCobaLagi: provider.muatKasbon,
      );
    }
    if (daftar.isEmpty) {
      return StatusKosong(
        ikon: Icons.people_outline,
        judul: provider.kataKunci.isEmpty
            ? 'Belum ada data pelanggan'
            : 'Pelanggan tidak ditemukan',
        subjudul: provider.kataKunci.isEmpty
            ? 'Ketuk tombol + Pelanggan untuk menambahkan.'
            : 'Coba kata kunci lain.',
      );
    }

    return RefreshIndicator(
      onRefresh: provider.muatKasbon,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 84),
        itemCount: daftar.length,
        itemBuilder: (context, index) {
          final item = daftar[index];
          final sisa = item.sisaUtang;

          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              leading: CircleAvatar(
                backgroundColor:
                    sisa > 0 ? Colors.red.shade50 : Colors.green.shade50,
                child: Icon(
                  Icons.person,
                  color: sisa > 0 ? Colors.red : Colors.green,
                ),
              ),
              title: Text(
                item.pelanggan.nama,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                item.pelanggan.noHp.isEmpty
                    ? 'Tidak ada No. HP'
                    : item.pelanggan.noHp,
                style: const TextStyle(fontSize: 14),
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    sisa > 0 ? Formatters.formatRupiah(sisa) : 'Lunas',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: sisa > 0 ? Colors.red : Colors.green,
                    ),
                  ),
                  const Text('Lihat detail', style: TextStyle(fontSize: 12)),
                ],
              ),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        DetailKasbonScreen(idPelanggan: item.pelanggan.id!),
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
