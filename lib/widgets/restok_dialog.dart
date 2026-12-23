import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/produk.dart';
import '../providers/produk_provider.dart';
import '../utils/formatters.dart';

/// Dialog untuk menambah stok barang dan memperbarui harga modal terbaru.
class RestokDialog extends StatefulWidget {
  final Produk produk;

  const RestokDialog({super.key, required this.produk});

  @override
  State<RestokDialog> createState() => _RestokDialogState();
}

class _RestokDialogState extends State<RestokDialog> {
  final _jumlahController = TextEditingController();
  late final TextEditingController _modalController;
  String? _errorText;
  bool _sedangMenyimpan = false;

  @override
  void initState() {
    super.initState();
    _modalController = TextEditingController(
      text: widget.produk.hargaModal.toString(),
    );
  }

  @override
  void dispose() {
    _jumlahController.dispose();
    _modalController.dispose();
    super.dispose();
  }

  Future<void> _simpanRestok() async {
    if (_sedangMenyimpan) return;

    final jumlah = int.tryParse(_jumlahController.text.trim()) ?? 0;
    final modalBaru = int.tryParse(_modalController.text.trim()) ?? -1;

    setState(() {
      _sedangMenyimpan = true;
      _errorText = null;
    });

    final pesanError = await context.read<ProdukProvider>().restokProduk(
          idProduk: widget.produk.id!,
          jumlahMasuk: jumlah,
          hargaModalBaru: modalBaru,
        );

    if (!mounted) return;

    if (pesanError != null) {
      setState(() {
        _errorText = pesanError;
        _sedangMenyimpan = false;
      });
      return;
    }

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Restok: ${widget.produk.nama}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Stok saat ini: ${widget.produk.stok} | Modal lama: ${Formatters.formatRupiah(widget.produk.hargaModal)}',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _jumlahController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Jumlah Masuk',
                hintText: 'Contoh: 12',
              ),
              autofocus: true,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _modalController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Harga Modal Terbaru (Rp)',
                hintText: 'Contoh: 2500',
              ),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorText!,
                style: const TextStyle(color: Colors.red, fontSize: 14),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _sedangMenyimpan ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _sedangMenyimpan ? null : _simpanRestok,
          child: Text(_sedangMenyimpan ? 'Menyimpan...' : 'Simpan Restok'),
        ),
      ],
    );
  }
}
