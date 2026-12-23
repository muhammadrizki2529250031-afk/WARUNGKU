import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/produk.dart';
import '../models/restok.dart';
import '../providers/produk_provider.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/restok_dialog.dart';
import '../widgets/status_tampilan.dart';
import 'produk_form_screen.dart';

/// Halaman daftar produk modern: ringkas, filter status, tombol cepat Restok,
/// dan menu aksi (Ubah, Riwayat Restok, Nonaktifkan/Aktifkan).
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
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.warnaTeksSekunder,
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

  Future<void> _hapusProduk(Produk produk) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Produk?'),
        content: Text('Yakin ingin menghapus permanen "${produk.nama}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (setuju != true || !mounted) return;

    final err = await context.read<ProdukProvider>().hapusProduk(produk.id!);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? '${produk.nama} berhasil dihapus.'),
        backgroundColor: err != null ? Colors.red : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProdukProvider>();
    final daftar = provider.produkTerfilter;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Produk Warung'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: () => _bukaForm(),
              icon: const Icon(Icons.add_circle_outline),
              label: const Text('Tambah'),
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
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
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
                        onTap: () => provider
                            .setFilterStatus(FilterStatusProduk.menipis),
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
                        terpilih: provider.filterStatus ==
                            FilterStatusProduk.nonaktif,
                        onTap: () => provider
                            .setFilterStatus(FilterStatusProduk.nonaktif),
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
            ? 'Belum ada produk'
            : 'Produk tidak ditemukan',
        subjudul: provider.kataKunci.isEmpty
            ? 'Ketuk tombol + Tambah di pojok kanan atas untuk memasukkan barang.'
            : 'Coba kata kunci pencarian lain.',
      );
    }

    return RefreshIndicator(
      onRefresh: provider.muatProduk,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: daftar.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final p = daftar[index];
          final warnaStok = !p.aktif
              ? AppTheme.warnaTeksSekunder
              : p.stok == 0
                  ? const Color(0xFFDC2626)
                  : p.isStokMenipis
                      ? const Color(0xFFD97706)
                      : AppTheme.warnaUtama;

          return Card(
            color: p.aktif ? Colors.white : const Color(0xFFF1F5F9),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _bukaForm(produk: p),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  p.nama,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: p.aktif
                                        ? AppTheme.warnaTeksUtama
                                        : AppTheme.warnaTeksSekunder,
                                  ),
                                ),
                              ),
                              if (!p.aktif) ...[
                                const SizedBox(width: 8),
                                const _BadgeMini(
                                  teks: 'Nonaktif',
                                  warna: AppTheme.warnaTeksSekunder,
                                ),
                              ] else if (p.stok == 0) ...[
                                const SizedBox(width: 8),
                                const _BadgeMini(
                                  teks: 'Habis',
                                  warna: Color(0xFFDC2626),
                                ),
                              ] else if (p.isStokMenipis) ...[
                                const SizedBox(width: 8),
                                const _BadgeMini(
                                  teks: 'Menipis',
                                  warna: Color(0xFFD97706),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${Formatters.formatRupiah(p.hargaJual)}  •  Modal ${Formatters.formatRupiah(p.hargaModal)}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.warnaTeksSekunder,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Stok: ${p.stok} (Min ${p.stokMinimum})',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: warnaStok,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (p.aktif)
                      InkWell(
                        onTap: () => _bukaRestok(p),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            '+ Restok',
                            style: TextStyle(
                              color: AppTheme.warnaUtama,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    PopupMenuButton<String>(
                      icon: const Icon(
                        Icons.more_vert,
                        color: AppTheme.warnaTeksSekunder,
                      ),
                      onSelected: (aksi) {
                        if (aksi == 'ubah') _bukaForm(produk: p);
                        if (aksi == 'riwayat') _lihatRiwayatRestok(p);
                        if (aksi == 'status') _toggleStatus(p);
                        if (aksi == 'hapus') _hapusProduk(p);
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: 'ubah',
                          child: Text('Ubah Produk'),
                        ),
                        const PopupMenuItem(
                          value: 'riwayat',
                          child: Text('Riwayat Restok'),
                        ),
                        PopupMenuItem(
                          value: 'status',
                          child: Text(
                            p.aktif ? 'Nonaktifkan' : 'Aktifkan Kembali',
                            style: TextStyle(
                              color: p.aktif ? Colors.orange : AppTheme.warnaUtama,
                            ),
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'hapus',
                          child: Text(
                            'Hapus Permanen',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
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

class _BadgeMini extends StatelessWidget {
  final String teks;
  final Color warna;

  const _BadgeMini({required this.teks, required this.warna});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        teks,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: warna,
        ),
      ),
    );
  }
}
