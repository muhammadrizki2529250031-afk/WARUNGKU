import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/kasbon_provider.dart';

/// Dialog tambah pelanggan baru yang dapat dipakai ulang
/// di layar Kasbon maupun saat transaksi Kasbon di layar Kasir.
class TambahPelangganDialog extends StatefulWidget {
  const TambahPelangganDialog({super.key});

  @override
  State<TambahPelangganDialog> createState() => _TambahPelangganDialogState();
}

class _TambahPelangganDialogState extends State<TambahPelangganDialog> {
  final _namaController = TextEditingController();
  final _hpController = TextEditingController();
  String? _errorText;
  bool _sedangMenyimpan = false;

  @override
  void dispose() {
    _namaController.dispose();
    _hpController.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_sedangMenyimpan) return;

    setState(() {
      _sedangMenyimpan = true;
      _errorText = null;
    });

    final hasil = await context.read<KasbonProvider>().tambahPelanggan(
          nama: _namaController.text,
          noHp: _hpController.text,
        );

    if (!mounted) return;

    if (hasil.error != null) {
      setState(() {
        _errorText = hasil.error;
        _sedangMenyimpan = false;
      });
      return;
    }

    Navigator.of(context).pop(hasil.idPelanggan);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah Pelanggan Baru'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _namaController,
              textCapitalization: TextCapitalization.words,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Nama Pelanggan',
                hintText: 'Contoh: Bu Siti',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _hpController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'No. HP (Opsional)',
                hintText: 'Contoh: 08123456789',
              ),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _errorText!,
                  style: const TextStyle(color: Colors.red, fontSize: 14),
                ),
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
          onPressed: _sedangMenyimpan ? null : _simpan,
          child: Text(_sedangMenyimpan ? 'Menyimpan...' : 'Simpan'),
        ),
      ],
    );
  }
}
