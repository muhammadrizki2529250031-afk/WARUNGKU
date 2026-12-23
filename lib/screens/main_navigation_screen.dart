import 'package:flutter/material.dart';
import 'beranda_screen.dart';
import 'kasbon_screen.dart';
import 'kasir_screen.dart';
import 'laporan_screen.dart';
import 'produk_screen.dart';

/// Kerangka navigasi utama dengan 5 menu bawah:
/// Beranda, Kasir, Produk, Kasbon, Laporan.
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
  }

  @override
  Widget build(BuildContext context) {
    // Menggunakan IndexedStack agar keranjang Kasir tidak hilang saat pindah menu.
    final halaman = [
      BerandaScreen(onBukaKasir: () => _pindahTab(1)),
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
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indeksAktif,
        onDestinationSelected: _pindahTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.point_of_sale_outlined),
            selectedIcon: Icon(Icons.point_of_sale),
            label: 'Kasir',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Produk',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Kasbon',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Laporan',
          ),
        ],
      ),
    );
  }
}
