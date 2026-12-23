import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/keranjang_item.dart';
import '../models/produk.dart';
import '../providers/kasbon_provider.dart';
import '../providers/kasir_provider.dart';
import '../providers/laporan_provider.dart';
import '../providers/produk_provider.dart';
import '../providers/riwayat_provider.dart';
import '../utils/formatters.dart';
import '../utils/kalkulator_warung.dart';
import '../widgets/status_tampilan.dart';
import '../widgets/tambah_pelanggan_dialog.dart';
import 'struk_screen.dart';

/// Halaman Kasir untuk memilih barang, mengatur keranjang cepat, dan memproses pembayaran.
class KasirScreen extends StatefulWidget {
  const KasirScreen({super.key});

  @override
  State<KasirScreen> createState() => _KasirScreenState();
}

class _KasirScreenState extends State<KasirScreen> {
  final _cariController = TextEditingController();

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  void _ketukProduk(Produk produk) {
    final pesan = context.read<KasirProvider>().tambahKeKeranjang(produk);
    if (pesan != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pesan), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _bukaKeranjangPembayaran() async {
    final idPenjualan = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => const _SheetPembayaran(),
    );

    if (idPenjualan != null && mounted) {
      await Future.wait([
        context.read<ProdukProvider>().muatProduk(),
        context.read<KasbonProvider>().muatKasbon(),
        context.read<RiwayatProvider>().muatRiwayat(),
        context.read<LaporanProvider>().muatLaporan(),
      ]);

      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => StrukScreen(idPenjualan: idPenjualan),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final produkProv = context.watch<ProdukProvider>();
    final kasirProv = context.watch<KasirProvider>();

    final query = kasirProv.kataKunci.trim().toLowerCase();
    final daftarProduk = produkProv.produkAktif.where((p) {
      if (query.isEmpty) return true;
      return p.nama.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kasir'),
        actions: [
          if (kasirProv.keranjang.isNotEmpty)
            IconButton(
              tooltip: 'Kosongkan Keranjang',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () {
                kasirProv.kosongkanKeranjang();
              },
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: TextField(
              controller: _cariController,
              onChanged: kasirProv.setKataKunci,
              decoration: InputDecoration(
                hintText: 'Cari barang untuk dijual...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: kasirProv.kataKunci.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _cariController.clear();
                          kasirProv.setKataKunci('');
                        },
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: _buildDaftarProduk(produkProv, kasirProv, daftarProduk),
          ),
          _PanelTotalBawah(
            totalBelanja: kasirProv.totalBelanja,
            totalItem: kasirProv.totalItem,
            onBukaPembayaran:
                kasirProv.keranjang.isEmpty ? null : _bukaKeranjangPembayaran,
          ),
        ],
      ),
    );
  }

  Widget _buildDaftarProduk(
    ProdukProvider produkProv,
    KasirProvider kasirProv,
    List<Produk> daftar,
  ) {
    if (produkProv.isLoading) {
      return const StatusLoading(pesan: 'Memuat daftar produk...');
    }
    if (produkProv.errorMessage != null) {
      return StatusError(
        pesan: produkProv.errorMessage!,
        onCobaLagi: produkProv.muatProduk,
      );
    }
    if (daftar.isEmpty) {
      return const StatusKosong(
        ikon: Icons.shopping_basket_outlined,
        judul: 'Produk belum tersedia',
        subjudul: 'Tambahkan barang dagangan terlebih dahulu di menu Produk.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      itemCount: daftar.length,
      itemBuilder: (context, index) {
        final p = daftar[index];
        final stokHabis = p.stok <= 0;
        final qtyDiKeranjang = kasirProv.jumlahDiKeranjang(p.id!);

        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          color: stokHabis ? Colors.grey.shade200 : Colors.white,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: stokHabis ? null : () => _ketukProduk(p),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.nama,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: stokHabis
                                ? Colors.grey.shade600
                                : Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${Formatters.formatRupiah(p.hargaJual)}  •  Sisa stok: ${p.stok}',
                          style: TextStyle(
                            fontSize: 14,
                            color: stokHabis
                                ? Colors.red.shade400
                                : Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (stokHabis)
                    const Text(
                      'Habis',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    )
                  else if (qtyDiKeranjang > 0)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline,
                              color: Colors.red),
                          onPressed: () => kasirProv.ubahJumlah(
                            p.id!,
                            qtyDiKeranjang - 1,
                          ),
                        ),
                        Text(
                          '$qtyDiKeranjang',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline,
                              color: Colors.green),
                          onPressed: () => _ketukProduk(p),
                        ),
                      ],
                    )
                  else
                    const Icon(
                      Icons.add_circle_outline,
                      color: Colors.green,
                      size: 28,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PanelTotalBawah extends StatelessWidget {
  final int totalBelanja;
  final int totalItem;
  final VoidCallback? onBukaPembayaran;

  const _PanelTotalBawah({
    required this.totalBelanja,
    required this.totalItem,
    required this.onBukaPembayaran,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Total ($totalItem barang)',
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                ),
                Text(
                  Formatters.formatRupiah(totalBelanja),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1B8E3E),
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton.icon(
            onPressed: onBukaPembayaran,
            icon: const Icon(Icons.shopping_cart_checkout),
            label: const Text('Bayar'),
          ),
        ],
      ),
    );
  }
}

class _SheetPembayaran extends StatefulWidget {
  const _SheetPembayaran();

  @override
  State<_SheetPembayaran> createState() => _SheetPembayaranState();
}

class _SheetPembayaranState extends State<_SheetPembayaran> {
  String _metode = 'tunai';
  final _uangController = TextEditingController();
  int? _idPelangganTerpilih;

  @override
  void dispose() {
    _uangController.dispose();
    super.dispose();
  }

  Future<void> _ketikJumlahManual(KeranjangItem item) async {
    final controller = TextEditingController(text: item.jumlah.toString());
    final hasil = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Jumlah: ${item.produk.nama}'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Masukkan jumlah (maks ${item.produk.stok})',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final angka = int.tryParse(controller.text.trim()) ?? 0;
              Navigator.of(ctx).pop(angka);
            },
            child: const Text('Terapkan'),
          ),
        ],
      ),
    );

    if (hasil != null && mounted) {
      final pesan = context
          .read<KasirProvider>()
          .aturJumlahDariKetik(item.produk.id!, hasil);
      if (pesan != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(pesan), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _tambahPelangganBaru() async {
    final idBaru = await showDialog<int>(
      context: context,
      builder: (_) => const TambahPelangganDialog(),
    );
    if (idBaru != null && mounted) {
      setState(() {
        _idPelangganTerpilih = idBaru;
      });
    }
  }

  Future<void> _konfirmasiDanSimpan() async {
    final kasirProv = context.read<KasirProvider>();
    if (kasirProv.sedangMenyimpan) return;

    final total = kasirProv.totalBelanja;
    final uangDiterima = int.tryParse(_uangController.text.trim()) ?? 0;

    if (_metode == 'tunai' && uangDiterima < total) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Uang diterima masih kurang dari total belanja.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_metode == 'kasbon' && _idPelangganTerpilih == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih pelanggan untuk transaksi kasbon.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final setuju = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Transaksi'),
        content: Text(
          _metode == 'tunai'
              ? 'Total: ${Formatters.formatRupiah(total)}\n'
                  'Uang Diterima: ${Formatters.formatRupiah(uangDiterima)}\n'
                  'Kembalian: ${Formatters.formatRupiah(KalkulatorWarung.hitungKembalian(uangDiterima, total))}'
              : 'Catat transaksi sebesar ${Formatters.formatRupiah(total)} sebagai Kasbon?',
          style: const TextStyle(fontSize: 15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Periksa Lagi'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Ya, Simpan'),
          ),
        ],
      ),
    );

    if (setuju != true || !mounted) return;

    final hasil = await kasirProv.simpanTransaksi(
      metode: _metode,
      uangDiterima: uangDiterima,
      idPelanggan: _idPelangganTerpilih,
    );

    if (!mounted) return;

    if (hasil.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(hasil.error!), backgroundColor: Colors.red),
      );
      return;
    }

    Navigator.of(context).pop(hasil.idPenjualan);
  }

  @override
  Widget build(BuildContext context) {
    final kasirProv = context.watch<KasirProvider>();
    final kasbonProv = context.watch<KasbonProvider>();
    final total = kasirProv.totalBelanja;
    final uangInput = int.tryParse(_uangController.text.trim()) ?? 0;
    final kembalian = KalkulatorWarung.hitungKembalian(uangInput, total);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.88,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        builder: (context, scrollController) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Keranjang & Pembayaran',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (kasirProv.keranjang.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Text(
                          'Keranjang kosong.',
                          textAlign: TextAlign.center,
                        ),
                      )
                    else
                      ...kasirProv.keranjang.map((item) {
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.produk.nama,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        '${Formatters.formatRupiah(item.produk.hargaJual)} x ${item.jumlah} = ${Formatters.formatRupiah(item.subtotal)}',
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline),
                                  onPressed: () => kasirProv.ubahJumlah(
                                    item.produk.id!,
                                    item.jumlah - 1,
                                  ),
                                ),
                                InkWell(
                                  onTap: () => _ketikJumlahManual(item),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                        color: Colors.grey.shade400,
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '${item.jumlah}',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline),
                                  onPressed: () {
                                    final err = kasirProv.ubahJumlah(
                                      item.produk.id!,
                                      item.jumlah + 1,
                                    );
                                    if (err != null) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(err),
                                          backgroundColor: Colors.red,
                                        ),
                                      );
                                    }
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                  onPressed: () => kasirProv
                                      .hapusDariKeranjang(item.produk.id!),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Belanja',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            Formatters.formatRupiah(total),
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1B8E3E),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Metode Pembayaran',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'tunai',
                          label: Text('Tunai'),
                          icon: Icon(Icons.payments_outlined),
                        ),
                        ButtonSegment(
                          value: 'kasbon',
                          label: Text('Kasbon'),
                          icon: Icon(Icons.person_outline),
                        ),
                      ],
                      selected: {_metode},
                      onSelectionChanged: (pilihan) {
                        setState(() {
                          _metode = pilihan.first;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    if (_metode == 'tunai') ...[
                      TextField(
                        controller: _uangController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Uang Diterima (Rp)',
                          hintText: 'Masukkan nominal uang',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: () {
                              _uangController.text = total.toString();
                              setState(() {});
                            },
                            child: const Text('Uang Pas'),
                          ),
                          for (final nominal in [
                            5000,
                            10000,
                            20000,
                            50000,
                            100000
                          ])
                            OutlinedButton(
                              onPressed: () {
                                _uangController.text = nominal.toString();
                                setState(() {});
                              },
                              child: Text(Formatters.formatRupiah(nominal)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Kembalian:',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            kembalian < 0
                                ? 'Kurang ${Formatters.formatRupiah(kembalian.abs())}'
                                : Formatters.formatRupiah(kembalian),
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: kembalian < 0 ? Colors.red : Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              initialValue: _idPelangganTerpilih,
                              hint: const Text('Pilih pelanggan'),
                              items: kasbonProv.semuaKasbon.map((k) {
                                return DropdownMenuItem<int>(
                                  value: k.pelanggan.id,
                                  child: Text(k.pelanggan.nama),
                                );
                              }).toList(),
                              onChanged: (val) {
                                setState(() {
                                  _idPelangganTerpilih = val;
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: _tambahPelangganBaru,
                            icon: const Icon(Icons.person_add_alt_1),
                            label: const Text('Baru'),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 22),
                    ElevatedButton.icon(
                      onPressed: (kasirProv.keranjang.isEmpty ||
                              kasirProv.sedangMenyimpan)
                          ? null
                          : _konfirmasiDanSimpan,
                      icon: const Icon(Icons.check_circle_outline),
                      label: Text(
                        kasirProv.sedangMenyimpan
                            ? 'Menyimpan...'
                            : 'Simpan Transaksi',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
