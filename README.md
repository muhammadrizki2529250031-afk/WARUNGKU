# Warungku — Aplikasi Kasir Warung Offline

Aplikasi kasir Android berbasis **Flutter** dan **SQLite (`sqflite`)** yang dirancang khusus untuk warung kelontong agar transaksi cepat, stok terpantau, kasbon rapi, dan modal tidak tercampur dengan laba.

## Fitur Utama
- **Beranda**: Ringkasan omzet, laba kotor, jumlah transaksi hari ini, total kasbon aktif, daftar stok menipis (ketuk untuk restok), dan tombol cepat **Transaksi Baru**.
- **Kasir**: Pencarian produk, tambah ke keranjang dengan 1 ketukan, stok 0 otomatis nonaktif/abu-abu, metode **Tunai** (uang pas & nominal cepat) dan **Kasbon**, konfirmasi sebelum simpan, serta langsung menampilkan **Struk**.
- **Produk & Restok**: Tambah/ubah produk, peringatan jika harga jual di bawah harga modal, restok sekaligus update harga modal terbaru, dan nonaktifkan/aktifkan produk.
- **Kasbon**: Daftar pelanggan diurutkan dari utang terbesar, detail belanja & riwayat bayar, bayar sebagian atau lunasi.
- **Laporan**: Filter Hari Ini, 7 Hari, Bulan Ini, dan Rentang Tanggal; omzet, modal terjual, laba kotor, uang diterima, dan 5 produk terlaris.
- **Riwayat & Struk**: Daftar transaksi terbaru di atas dengan filter tanggal dan tampilan struk lengkap.

## Struktur Folder
```text
lib/
 ├── database/   # Koneksi SQLite, query per fitur, dan seed data contoh
 ├── models/     # Class model data (Produk, Penjualan, Pelanggan, dll.)
 ├── providers/  # State management & logika validasi (Provider)
 ├── screens/    # Halaman antarmuka pengguna
 ├── utils/      # Tema Material 3, formatter Rupiah/tanggal, rumus hitung
 └── widgets/    # Komponen UI yang dipakai ulang
docs/
 └── PANDUAN_BAGIAN_TIM.md  # Penjelasan lengkap bagian Rio, Riski, Kevin, dan Saya
```

## Cara Menjalankan di Laptop
Karena folder `android/` belum disertakan di repositori ini, jalankan perintah berikut sekali saja di dalam folder `warungku`:

```bash
flutter create . --project-name warungku --platforms=android
flutter pub get
flutter test
flutter run
```
