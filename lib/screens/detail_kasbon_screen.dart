import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/bayar_kasbon.dart';
import '../models/pelanggan.dart';
import '../models/penjualan.dart';
import '../providers/kasbon_provider.dart';
import '../providers/laporan_provider.dart';
import '../providers/pengaturan_provider.dart';
import '../utils/formatters.dart';
import '../utils/kalkulator_warung.dart';
import '../widgets/status_tampilan.dart';
import 'struk_screen.dart';

/// Halaman detail utang pelanggan: edit profil pelanggan, salin tagihan WA,
/// sisa utang, daftar belanja kasbon, riwayat pembayaran, serta Bayar Sebagian / Lunasi.
class DetailKasbonScreen extends StatefulWidget {
  final int idPelanggan;

  const DetailKasbonScreen({super.key, required this.idPelanggan});

  @override
  State<DetailKasbonScreen> createState() => _DetailKasbonScreenState();
}

class _DetailKasbonScreenState extends State<DetailKasbonScreen> {
  late Future<
      ({
        Pelanggan pelanggan,
        List<Penjualan> belanjaKasbon,
        List<BayarKasbon> riwayatBayar,
      })> _futureDetail;

  @override
  void initState() {
    super.initState();
    _muatDetail();
  }

  void _muatDetail() {
    _futureDetail =
        context.read<KasbonProvider>().ambilDetailKasbon(widget.idPelanggan);
  }

  Future<void> _editPelanggan(Pelanggan pel) async {
    final namaCtrl = TextEditingController(text: pel.nama);
    final hpCtrl = TextEditingController(text: pel.noHp);

    final simpan = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ubah Data Pelanggan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: namaCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nama Pelanggan'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: hpCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'No. HP (Opsional)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (simpan == true && mounted) {
      final err = await context.read<KasbonProvider>().ubahPelanggan(
            idPelanggan: pel.id!,
            nama: namaCtrl.text,
            noHp: hpCtrl.text,
          );
      if (!mounted) return;
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err), backgroundColor: Colors.red),
        );
      } else {
        setState(_muatDetail);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Data pelanggan diperbarui.')),
        );
      }
    }
  }

  Future<void> _salinTagihan(Pelanggan pel, int sisaUtang) async {
    final namaWarung = context.read<PengaturanProvider>().data.namaWarung;
    final pesan =
        'Halo ${pel.nama},\n'
        'Berikut pengingat catatan kasbon Anda di *$namaWarung*:\n'
        'Sisa tagihan: *${Formatters.formatRupiah(sisaUtang)}*\n\n'
        'Terima kasih atas kepercayaannya.';

    await Clipboard.setData(ClipboardData(text: pesan));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Pesan tagihan disalin. Siap ditempel ke WhatsApp.'),
      ),
    );
  }

  Future<void> _prosesBayar(int nominal, int sisaUtang) async {
    final pesanError = await context.read<KasbonProvider>().bayarKasbon(
          idPelanggan: widget.idPelanggan,
          nominal: nominal,
          sisaUtangSaatIni: sisaUtang,
        );

    if (!mounted) return;

    if (pesanError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pesanError), backgroundColor: Colors.red),
      );
      return;
    }

    await context.read<LaporanProvider>().muatLaporan();
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Pembayaran ${Formatters.formatRupiah(nominal)} berhasil dicatat.',
        ),
      ),
    );
    setState(_muatDetail);
  }

  Future<void> _bukaDialogBayarSebagian(int sisaUtang) async {
    final controller = TextEditingController();
    final nominal = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bayar Sebagian'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Nominal Bayar (Rp)',
            helperText: 'Maksimal ${Formatters.formatRupiah(sisaUtang)}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final val = int.tryParse(controller.text.trim()) ?? 0;
              Navigator.of(ctx).pop(val);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (nominal != null && mounted) {
      await _prosesBayar(nominal, sisaUtang);
    }
  }

  Future<void> _konfirmasiLunasi(int sisaUtang) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Lunasi Kasbon'),
        content: Text(
          'Catat pelunasan sebesar ${Formatters.formatRupiah(sisaUtang)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Ya, Lunasi'),
          ),
        ],
      ),
    );

    if (setuju == true && mounted) {
      await _prosesBayar(sisaUtang, sisaUtang);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Kasbon')),
      body: FutureBuilder(
        future: _futureDetail,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const StatusLoading(pesan: 'Memuat detail kasbon...');
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return StatusError(
              pesan: 'Gagal memuat detail kasbon.',
              onCobaLagi: () => setState(_muatDetail),
            );
          }

          final data = snapshot.data!;
          final totalKasbon =
              data.belanjaKasbon.fold<int>(0, (s, p) => s + p.total);
          final totalBayar =
              data.riwayatBayar.fold<int>(0, (s, b) => s + b.nominal);
          final sisaUtang =
              KalkulatorWarung.hitungSisaKasbon(totalKasbon, totalBayar);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  data.pelanggan.nama,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (data.pelanggan.noHp.isNotEmpty)
                                  Text(
                                    data.pelanggan.noHp,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Ubah Pelanggan',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _editPelanggan(data.pelanggan),
                          ),
                          IconButton(
                            tooltip: 'Hapus Pelanggan',
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.red),
                            onPressed: () async {
                              final setuju = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Hapus Pelanggan?'),
                                  content: Text(
                                    'Hapus permanen "${data.pelanggan.nama}"?',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.of(ctx).pop(false),
                                      child: const Text('Batal'),
                                    ),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.red,
                                      ),
                                      onPressed: () =>
                                          Navigator.of(ctx).pop(true),
                                      child: const Text('Hapus'),
                                    ),
                                  ],
                                ),
                              );
                              if (setuju != true || !context.mounted) return;
                              final err = await context
                                  .read<KasbonProvider>()
                                  .hapusPelanggan(data.pelanggan.id!);
                              if (!context.mounted) return;
                              if (err != null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(err),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              } else {
                                Navigator.of(context).pop();
                              }
                            },
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      const Text(
                        'Sisa Utang Saat Ini',
                        style: TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        Formatters.formatRupiah(sisaUtang),
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: sisaUtang > 0 ? Colors.red : Colors.green,
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (sisaUtang > 0) ...[
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () =>
                                    _bukaDialogBayarSebagian(sisaUtang),
                                child: const Text('Bayar Sebagian'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () => _konfirmasiLunasi(sisaUtang),
                                child: const Text('Lunasi'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                _salinTagihan(data.pelanggan, sisaUtang),
                            icon: const Icon(Icons.copy),
                            label: const Text('Salin Pengingat Tagihan (WA)'),
                          ),
                        ),
                      ] else
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_circle, color: Colors.green),
                              SizedBox(width: 8),
                              Text(
                                'Kasbon sudah lunas',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Daftar Belanja Kasbon',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (data.belanjaKasbon.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Belum ada catatan belanja kasbon.'),
                  ),
                )
              else
                ...data.belanjaKasbon.map((p) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(
                        'Transaksi #${p.id.toString().padLeft(4, '0')} • ${Formatters.formatRupiah(p.total)}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        Formatters.formatTanggalWaktu(
                          Formatters.parseTanggalDb(p.tanggal),
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => StrukScreen(idPenjualan: p.id!),
                          ),
                        );
                      },
                    ),
                  );
                }),
              const SizedBox(height: 18),
              const Text(
                'Riwayat Pembayaran',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (data.riwayatBayar.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Belum ada pembayaran kasbon.'),
                  ),
                )
              else
                ...data.riwayatBayar.map((b) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.payments, color: Colors.green),
                      title: Text(
                        Formatters.formatRupiah(b.nominal),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        Formatters.formatTanggalWaktu(
                          Formatters.parseTanggalDb(b.tanggal),
                        ),
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}
