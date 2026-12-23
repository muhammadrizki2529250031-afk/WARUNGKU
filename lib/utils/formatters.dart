import 'package:intl/intl.dart';

/// Kelas pembantu untuk memformat angka uang (Rp12.500)
/// dan tanggal ke gaya Indonesia.
class Formatters {
  static final NumberFormat _rupiahFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );

  /// Mengubah angka integer menjadi format Rupiah, contoh: 12500 -> Rp12.500
  static String formatRupiah(int nominal) {
    return _rupiahFormat.format(nominal);
  }

  /// Mengubah DateTime menjadi format tanggal Indonesia, contoh: 23 Des 2026
  static String formatTanggal(DateTime tanggal) {
    return DateFormat('d MMM yyyy', 'id_ID').format(tanggal);
  }

  /// Mengubah DateTime menjadi format tanggal lengkap dengan jam, contoh: 23 Des 2026, 14:30
  static String formatTanggalWaktu(DateTime tanggal) {
    return DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(tanggal);
  }

  /// Mengubah string ISO-8601 dari database menjadi DateTime.
  static DateTime parseTanggalDb(String teksTanggal) {
    return DateTime.tryParse(teksTanggal) ?? DateTime.now();
  }

  /// Mengubah DateTime menjadi string ISO-8601 untuk disimpan ke SQLite.
  static String toDbString(DateTime tanggal) {
    return tanggal.toIso8601String();
  }
}
