import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../database/database_helper.dart';
import '../database/seed_data.dart';
import '../providers/kasbon_provider.dart';
import '../providers/kasir_provider.dart';
import '../providers/laporan_provider.dart';
import '../providers/pengaturan_provider.dart';
import '../providers/produk_provider.dart';
import '../providers/riwayat_provider.dart';

/// Halaman Pengaturan Warung: ubah profil warung, backup/restore data JSON,
/// isi data demo opsional, dan reset database.
class PengaturanScreen extends StatefulWidget {
  const PengaturanScreen({super.key});

  @override
  State<PengaturanScreen> createState() => _PengaturanScreenState();
}

class _PengaturanScreenState extends State<PengaturanScreen> {
  late final TextEditingController _namaController;
  late final TextEditingController _alamatController;
  late final TextEditingController _hpController;
  late final TextEditingController _catatanController;
  bool _sedangProses = false;

  @override
  void initState() {
    super.initState();
    final data = context.read<PengaturanProvider>().data;
    _namaController = TextEditingController(text: data.namaWarung);
    _alamatController = TextEditingController(text: data.alamat);
    _hpController = TextEditingController(text: data.noHp);
    _catatanController = TextEditingController(text: data.catatanStruk);
  }

  @override
  void dispose() {
    _namaController.dispose();
    _alamatController.dispose();
    _hpController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  Future<void> _muatUlangSemuaProvider() async {
    await Future.wait([
      context.read<PengaturanProvider>().muatPengaturan(),
      context.read<ProdukProvider>().muatProduk(),
      context.read<KasbonProvider>().muatKasbon(),
      context.read<RiwayatProvider>().muatRiwayat(),
      context.read<LaporanProvider>().muatLaporan(),
    ]);
    if (mounted) {
      context.read<KasirProvider>().kosongkanKeranjang();
    }
  }

  Future<void> _simpanProfil() async {
    if (_sedangProses) return;
    setState(() => _sedangProses = true);

    final err = await context.read<PengaturanProvider>().simpanPengaturan(
          namaWarung: _namaController.text,
          alamat: _alamatController.text,
          noHp: _hpController.text,
          catatanStruk: _catatanController.text,
        );

    if (!mounted) return;
    setState(() => _sedangProses = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? 'Profil warung berhasil disimpan.'),
        backgroundColor: err != null ? Colors.red : null,
      ),
    );
  }

  Future<void> _backupData() async {
    try {
      final jsonStr = await DatabaseHelper.instance.exportBackupJson();
      await Clipboard.setData(ClipboardData(text: jsonStr));
      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Backup Data Berhasil'),
          content: const Text(
            'Seluruh data warung (produk, pelanggan, transaksi, kasbon, restok, dan pengaturan) sudah disalin ke Clipboard.\n\n'
            'Silakan tempel dan simpan ke Catatan, WhatsApp diri sendiri, atau Google Drive Anda sebagai cadangan.',
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Mengerti'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal membuat backup data.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _restoreData() async {
    final controller = TextEditingController();
    final jsonStr = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore Data Backup'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tempel teks JSON hasil backup di bawah ini. Perhatian: data saat ini akan digantikan oleh data backup.',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLines: 6,
                decoration: const InputDecoration(
                  hintText: 'Tempel JSON backup di sini...',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Restore'),
          ),
        ],
      ),
    );

    if (jsonStr == null || jsonStr.isEmpty || !mounted) return;

    try {
      await DatabaseHelper.instance.importBackupJson(jsonStr);
      await _muatUlangSemuaProvider();
      if (!mounted) return;

      final p = context.read<PengaturanProvider>().data;
      _namaController.text = p.namaWarung;
      _alamatController.text = p.alamat;
      _hpController.text = p.noHp;
      _catatanController.text = p.catatanStruk;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Data berhasil dipulihkan dari backup.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Format JSON backup tidak valid atau rusak.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _isiDataContoh() async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Isi Data Contoh?'),
        content: const Text(
          'Fitur ini hanya untuk simulasi/demo jika database masih kosong (20 produk, 4 pelanggan, 15 transaksi). Lanjutkan?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Ya, Isi'),
          ),
        ],
      ),
    );

    if (setuju != true || !mounted) return;

    await SeedData.isiJikaKosong();
    await _muatUlangSemuaProvider();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Data contoh selesai diperiksa/diisi.')),
    );
  }

  Future<void> _resetSemuaData() async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Semua Data?'),
        content: const Text(
          'PERINGATAN: Seluruh produk, pelanggan, transaksi, kasbon, dan riwayat restok akan dihapus permanen agar warung bisa mulai dari nol. Pastikan Anda sudah Backup data jika diperlukan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus Semua'),
          ),
        ],
      ),
    );

    if (setuju != true || !mounted) return;

    await DatabaseHelper.instance.resetSemuaData();
    await _muatUlangSemuaProvider();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Semua data transaksi & produk telah dikosongkan.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan Warung')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Profil Warung (Tampil di Beranda & Struk)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _namaController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nama Warung',
                hintText: 'Contoh: Warung Berkah',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _alamatController,
              decoration: const InputDecoration(
                labelText: 'Alamat Warung (Opsional)',
                hintText: 'Contoh: Jl. Merdeka No. 12',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _hpController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'No. HP / WhatsApp (Opsional)',
                hintText: 'Contoh: 081234567890',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _catatanController,
              decoration: const InputDecoration(
                labelText: 'Catatan Kaki Struk',
                hintText: 'Contoh: Terima kasih telah berbelanja!',
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _sedangProses ? null : _simpanProfil,
              icon: const Icon(Icons.save),
              label: const Text('Simpan Profil Warung'),
            ),
            const Divider(height: 36),
            const Text(
              'Cadangan & Manajemen Data',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _backupData,
              icon: const Icon(Icons.backup_outlined),
              label: const Text('Backup Data (Salin JSON)'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _restoreData,
              icon: const Icon(Icons.restore),
              label: const Text('Restore Data dari JSON'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _isiDataContoh,
              icon: const Icon(Icons.dataset_outlined),
              label: const Text('Isi Data Contoh (Mode Demo)'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
                side: const BorderSide(color: Colors.red),
              ),
              onPressed: _resetSemuaData,
              icon: const Icon(Icons.delete_forever_outlined),
              label: const Text('Reset / Kosongkan Semua Data'),
            ),
          ],
        ),
      ),
    );
  }
}
