import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/produk.dart';
import '../models/restok.dart';
import '../providers/produk_provider.dart';
import '../utils/formatters.dart';
import '../widgets/restok_dialog.dart';
import '../widgets/status_tampilan.dart';
import 'produk_form_screen.dart';

/// Halaman daftar produk dengan filter status, pencarian, penanda stok menipis,
/// riwayat restok, edit, dan nonaktifkan/aktifkan kembali.
class ProdukScreen extends StatefulWidget {
  const ProdukScreen({super.key});

  @override
  State<ProdukScreen> createState() => _ProdukScreenState();
}

class _ProdukScreenState extends State<ProdukScreen> {
  final _cariController = TextEditingController();

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  Future<void> _bukaForm({Produk? produk}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProdukFormScreen(produkEdit: produk),
      ),
    );
  }

  Future<void> _bukaRestok(Produk produk) async {
    final berhasil = await showDialog<bool>(
      context: context,
      builder: (_) => RestokDialog(produk: produk),
    );
    if (berhasil == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Stok ${produk.nama} berhasil ditambahkan.')),
      );
    }
  }

  Future<void> _lihatRiwayatRestok(Produk produk) async {
    final daftar =
        await context.read<ProdukProvider>().ambilRiwayatRestok(produk.id!);
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Riwayat Restok: ${produk.nama}'),
        content: SizedBox(
          width: double.maxFinite,
          child: daftar.isEmpty
              ? const Text('Belum ada riwayat restok untuk produk ini.')
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: daftar.length,
                  separatorBuilder: (_, __) => const Divider(height: 12),
                  itemBuilder: (_, index) {
                    final Restok r = daftar[index];
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '+${r.jumlah} pcs',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                Formatters.formatTanggalWaktu(
                                  Formatters.parseTanggalDb(r.tanggal),
                                ),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          'Modal ${Formatters.formatRupiah(r.hargaModal)}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    );
                  },
                ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleStatus(Produk produk) async {
    final statusBaru = !produk.aktif;
    final pesanError = await context
        .read<ProdukProvider>()
        .ubahStatusAktif(produk.id!, statusBaru);
    if (!mounted) return;
    if (pesanError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pesanError), backgroundColor: Colors.red),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            statusBaru
                ? '${produk.nama} diaktifkan kembali.'
                : '${produk.nama} dinonaktifkan.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProdukProvider>();
    final daftar = provider.produkTerfilter;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Produk Warung'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _bukaForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: TextField(
              controller: _cariController,
              onChanged: provider.setKataKunci,
              decoration: InputDecoration(
                hintText: 'Cari nama produk...',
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
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                _FilterChipProduk(
                  label: 'Semua (${provider.semuaProduk.length})',
                  terpilih:
                      provider.filterStatus == FilterStatusProduk.semua,
                  onTap: () =>
                      provider.setFilterStatus(FilterStatusProduk.semua),
                ),
                const SizedBox(width: 8),
                _FilterChipProduk(
                  label: 'Menipis (${provider.stokMenipis.length})',
                  terpilih:
                      provider.filterStatus == FilterStatusProduk.menipis,
                  onTap: () =>
                      provider.setFilterStatus(FilterStatusProduk.menipis),
                ),
                const SizedBox(width: 8),
                _FilterChipProduk(
                  label: 'Habis',
                  terpilih:
                      provider.filterStatus == FilterStatusProduk.habis,
                  onTap: () =>
                      provider.setFilterStatus(FilterStatusProduk.habis),
                ),
                const SizedBox(width: 8),
                _FilterChipProduk(
                  label: 'Nonaktif',
                  terpilih:
                      provider.filterStatus == FilterStatusProduk.nonaktif,
                  onTap: () =>
                      provider.setFilterStatus(FilterStatusProduk.nonaktif),
                ),
              ],
            ),
          ),
          Expanded(
            child: _buildKonten(provider, daftar),
          ),
        ],
      ),
    );
  }

  Widget _buildKonten(ProdukProvider provider, List<Produk> daftar) {
    if (provider.isLoading) {
      return const StatusLoading(pesan: 'Memuat daftar produk...');
    }
    if (provider.errorMessage != null) {
      return StatusError(
        pesan: provider.errorMessage!,
        onCobaLagi: provider.muatProduk,
      );
    }
    if (daftar.isEmpty) {
      return StatusKosong(
        ikon: Icons.inventory_2_outlined,
        judul: provider.kataKunci.isEmpty
            ? 'Belum ada produk di kategori ini'
            : 'Produk tidak ditemukan',
        subjudul: provider.kataKunci.isEmpty
            ? 'Ketuk tombol + Tambah untuk memasukkan barang dagangan.'
            : 'Coba kata kunci pencarian lain.',
      );
    }

    return RefreshIndicator(
      onRefresh: provider.muatProduk,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 84),
        itemCount: daftar.length,
        itemBuilder: (context, index) {
          final p = daftar[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            color: p.aktif ? Colors.white : Colors.grey.shade200,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          p.nama,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: p.aktif ? Colors.black87 : Colors.grey.shade600,
                          ),
                        ),
                      ),
                      if (!p.aktif)
                        _BadgeStatus(
                          teks: 'Nonaktif',
                          warna: Colors.grey.shade600,
                        )
                      else if (p.stok == 0)
                        const _BadgeStatus(
                          teks: 'Stok Habis',
                          warna: Colors.red,
                        )
                      else if (p.isStokMenipis)
                        const _BadgeStatus(
                          teks: 'Stok Menipis',
                          warna: Colors.orange,
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Jual: ${Formatters.formatRupiah(p.hargaJual)}  |  Modal: ${Formatters.formatRupiah(p.hargaModal)}',
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Stok: ${p.stok} (Min: ${p.stokMinimum})',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: p.isStokMenipis ? Colors.red.shade700 : Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (p.aktif)
                        OutlinedButton.icon(
                          onPressed: () => _bukaRestok(p),
                          icon: const Icon(Icons.add_box_outlined, size: 18),
                          label: const Text('Restok'),
                        ),
                      OutlinedButton.icon(
                        onPressed: () => _bukaForm(produk: p),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Ubah'),
                      ),
                      TextButton.icon(
                        onPressed: () => _lihatRiwayatRestok(p),
                        icon: const Icon(Icons.history, size: 18),
                        label: const Text('Riwayat'),
                      ),
                      TextButton.icon(
                        onPressed: () => _toggleStatus(p),
                        icon: Icon(
                          p.aktif ? Icons.visibility_off : Icons.visibility,
                          size: 18,
                          color: p.aktif ? Colors.red : Colors.green,
                        ),
                        label: Text(
                          p.aktif ? 'Nonaktifkan' : 'Aktifkan',
                          style: TextStyle(
                            color: p.aktif ? Colors.red : Colors.green,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FilterChipProduk extends StatelessWidget {
  final String label;
  final bool terpilih;
  final VoidCallback onTap;

  const _FilterChipProduk({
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

class _BadgeStatus extends StatelessWidget {
  final String teks;
  final Color warna;

  const _BadgeStatus({required this.teks, required this.warna});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: warna),
      ),
      child: Text(
        teks,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: warna,
        ),
      ),
    );
  }
}
