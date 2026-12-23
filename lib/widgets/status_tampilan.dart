import 'package:flutter/material.dart';

/// Tampilan saat data sedang dimuat dari database.
class StatusLoading extends StatelessWidget {
  final String pesan;

  const StatusLoading({super.key, this.pesan = 'Memuat data...'});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 12),
          Text(pesan, style: const TextStyle(fontSize: 15)),
        ],
      ),
    );
  }
}

/// Tampilan saat daftar data masih kosong.
class StatusKosong extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String subjudul;

  const StatusKosong({
    super.key,
    required this.ikon,
    required this.judul,
    this.subjudul = '',
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 56, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            Text(
              judul,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (subjudul.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                subjudul,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Tampilan saat terjadi kegagalan memuat data beserta tombol Coba Lagi.
class StatusError extends StatelessWidget {
  final String pesan;
  final VoidCallback onCobaLagi;

  const StatusError({
    super.key,
    required this.pesan,
    required this.onCobaLagi,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 52, color: Colors.red),
            const SizedBox(height: 12),
            Text(
              pesan,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onCobaLagi,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
