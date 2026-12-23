import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/produk.dart';
import '../providers/produk_provider.dart';
import '../utils/formatters.dart';

/// Halaman form untuk menambah produk baru atau mengubah produk yang sudah ada.
class ProdukFormScreen extends StatefulWidget {
  final Produk? produkEdit;

  const ProdukFormScreen({super.key, this.produkEdit});

  @override
  State<ProdukFormScreen> createState() => _ProdukFormScreenState();
}

class _ProdukFormScreenState extends State<ProdukFormScreen> {
  final _namaController = TextEditingController();
  final _modalController = TextEditingController();
  final _jualController = TextEditingController();
  final _stokController = TextEditingController();
  final _stokMinController = TextEditingController(text: '5');

  bool _sedangMenyimpan = false;
  bool _hargaJualLebihRendah = false;
  int _selisihRugi = 0;

  bool get _isEdit => widget.produkEdit != null;

  @override
  void initState() {
    super.initState();
    final p = widget.produkEdit;
    if (p != null) {
      _namaController.text = p.nama;
      _modalController.text = p.hargaModal.toString();
      _jualController.text = p.hargaJual.toString();
      _stokController.text = p.stok.toString();
      _stokMinController.text = p.stokMinimum.toString();
      _cekPeringatanHarga();
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _modalController.dispose();
    _jualController.dispose();
    _stokController.dispose();
    _stokMinController.dispose();
    super.dispose();
  }

  void _cekPeringatanHarga() {
    final modal = int.tryParse(_modalController.text.trim()) ?? 0;
    final jual = int.tryParse(_jualController.text.trim()) ?? 0;
    setState(() {
      _hargaJualLebihRendah =
          _jualController.text.trim().isNotEmpty && jual < modal;
      _selisihRugi = modal - jual;
    });
  }

  Future<void> _simpan() async {
    if (_sedangMenyimpan) return;

    final nama = _namaController.text.trim();
    final modal = int.tryParse(_modalController.text.trim());
    final jual = int.tryParse(_jualController.text.trim());
    final stok = int.tryParse(_stokController.text.trim());
    final stokMin = int.tryParse(_stokMinController.text.trim());

    final provider = context.read<ProdukProvider>();
    final pesanValidasi = provider.validasiProduk(
      nama: nama,
      hargaModal: modal,
      hargaJual: jual,
      stok: stok,
      stokMinimum: stokMin,
    );

    if (pesanValidasi != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pesanValidasi), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _sedangMenyimpan = true);

    String? pesanError;
    if (_isEdit) {
      final produkBaru = widget.produkEdit!.copyWith(
        nama: nama,
        hargaModal: modal!,
        hargaJual: jual!,
        stok: stok!,
        stokMinimum: stokMin!,
      );
      pesanError = await provider.ubahProduk(produkBaru);
    } else {
      pesanError = await provider.tambahProduk(
        nama: nama,
        hargaModal: modal!,
        hargaJual: jual!,
        stokAwal: stok!,
        stokMinimum: stokMin!,
      );
    }

    if (!mounted) return;
    setState(() => _sedangMenyimpan = false);

    if (pesanError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pesanError), backgroundColor: Colors.red),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_isEdit ? 'Produk diperbarui.' : 'Produk ditambahkan.'),
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Ubah Produk' : 'Tambah Produk'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _namaController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nama Produk',
                  hintText: 'Contoh: Indomie Goreng',
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _modalController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => _cekPeringatanHarga(),
                decoration: const InputDecoration(
                  labelText: 'Harga Modal (Rp)',
                  hintText: 'Contoh: 2500',
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _jualController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => _cekPeringatanHarga(),
                decoration: const InputDecoration(
                  labelText: 'Harga Jual (Rp)',
                  hintText: 'Contoh: 3500',
                ),
              ),
              if (_hargaJualLebihRendah) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    border: Border.all(color: Colors.orange.shade400),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded,
                          color: Colors.orange),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Peringatan: Harga jual di bawah harga modal (rugi ${Formatters.formatRupiah(_selisihRugi)} per barang).',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _stokController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: _isEdit ? 'Stok Saat Ini' : 'Stok Awal',
                        hintText: 'Contoh: 20',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _stokMinController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Stok Minimum',
                        hintText: 'Contoh: 5',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _sedangMenyimpan ? null : _simpan,
                icon: const Icon(Icons.save),
                label: Text(_sedangMenyimpan ? 'Menyimpan...' : 'Simpan Produk'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
