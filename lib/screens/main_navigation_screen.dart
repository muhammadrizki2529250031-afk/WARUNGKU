import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/kasbon_provider.dart';
import '../providers/laporan_provider.dart';
import '../providers/pengaturan_provider.dart';
import '../providers/produk_provider.dart';
import '../utils/app_theme.dart';
import 'beranda_screen.dart';
import 'kasbon_screen.dart';
import 'kasir_screen.dart';
import 'laporan_screen.dart';
import 'produk_screen.dart';

/// Kerangka navigasi utama dengan 5 menu bawah + auto-sinkronisasi data
/// setiap berpindah tab agar semua device selalu menampilkan data terbaru.
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _indeksAktif = 0;

  void _pindahTab(int indeks) {
    setState(() {
      _indeksAktif = indeks;
    });

    // Sinkronisasi ringan dari Supabase saat berpindah tab
    if (indeks == 0) {
      context.read<PengaturanProvider>().muatPengaturan();
      context.read<ProdukProvider>().muatProduk();
      context.read<KasbonProvider>().muatKasbon();
    } else if (indeks == 1 || indeks == 2) {
      context.read<ProdukProvider>().muatProduk();
    } else if (indeks == 3) {
      context.read<KasbonProvider>().muatKasbon();
    } else if (indeks == 4) {
      context.read<LaporanProvider>().muatLaporan();
    }
  }

  @override
  Widget build(BuildContext context) {
    final halaman = [
      BerandaScreen(
        onBukaKasir: () => _pindahTab(1),
        onBukaProduk: () => _pindahTab(2),
      ),
      const KasirScreen(),
      const ProdukScreen(),
      const KasbonScreen(),
      const LaporanScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _indeksAktif,
        children: halaman,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: AppTheme.warnaBorder, width: 1),
          ),
        ),
        child: NavigationBar(
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFDCFCE7),
          elevation: 0,
          selectedIndex: _indeksAktif,
          onDestinationSelected: _pindahTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home, color: AppTheme.warnaUtama),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.point_of_sale_outlined),
              selectedIcon:
                  Icon(Icons.point_of_sale, color: AppTheme.warnaUtama),
              label: 'Kasir',
            ),
            NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2, color: AppTheme.warnaUtama),
              label: 'Produk',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon:
                  Icon(Icons.receipt_long, color: AppTheme.warnaUtama),
              label: 'Kasbon',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart, color: AppTheme.warnaUtama),
              label: 'Laporan',
            ),
          ],
        ),
      ),
    );
  }
}
