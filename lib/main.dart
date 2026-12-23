import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'database/database_helper.dart';
import 'providers/kasbon_provider.dart';
import 'providers/kasir_provider.dart';
import 'providers/laporan_provider.dart';
import 'providers/pengaturan_provider.dart';
import 'providers/produk_provider.dart';
import 'providers/riwayat_provider.dart';
import 'screens/main_navigation_screen.dart';
import 'utils/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  await DatabaseHelper.instance.database;

  // Aplikasi mulai dalam kondisi bersih untuk pemakaian real warung.
  runApp(const WarungkuApp());
}

class WarungkuApp extends StatelessWidget {
  const WarungkuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => PengaturanProvider()..muatPengaturan(),
        ),
        ChangeNotifierProvider(
          create: (_) => ProdukProvider()..muatProduk(),
        ),
        ChangeNotifierProvider(
          create: (_) => KasirProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => RiwayatProvider()..muatRiwayat(),
        ),
        ChangeNotifierProvider(
          create: (_) => KasbonProvider()..muatKasbon(),
        ),
        ChangeNotifierProvider(
          create: (_) => LaporanProvider()..muatLaporan(),
        ),
      ],
      child: MaterialApp(
        title: 'Warungku',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const MainNavigationScreen(),
      ),
    );
  }
}
