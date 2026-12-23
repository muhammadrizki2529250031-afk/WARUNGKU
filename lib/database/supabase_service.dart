import 'package:supabase/supabase.dart';

/// Menyediakan koneksi tunggal ke database online Supabase (PostgreSQL)
/// agar Android, Windows, dan Web selalu sinkron.
class SupabaseService {
  static const String supabaseUrl = 'https://ovsjtvykmyiekysyiwqt.supabase.co';
  static const String supabaseKey =
      'sb_publishable_0lYmsznqw35AkYQCpKg24A_4aM2m5QR';

  static final SupabaseClient client = SupabaseClient(
    supabaseUrl,
    supabaseKey,
  );
}
