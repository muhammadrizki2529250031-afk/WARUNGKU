# Panduan & Penjelasan Bagian Tim — Proyek UAS "Warungku"

Dokumen ini berisi penjelasan lengkap bagian masing-masing anggota tim (**Rio**, **Riski**, **Kevin**, dan **Saya**) untuk keperluan belajar, persiapan presentasi, dan tanya-jawab dosen. Setiap bagian ditulis dari sudut pandang **"saya"** agar mudah dipelajari dan disampaikan oleh masing-masing anggota.

---

# BAGIAN 1: RIO (Produk, Restok, Stok Menipis, dan Komponen Status Bersama)

## 1. Tugas dan Hasil Bagian Saya
Saya bertanggung jawab membangun modul **Manajemen Produk dan Restok** beserta komponen tampilan status bersama (*loading*, *kosong*, dan *gagal*).
Hasil yang saya buat:
- Daftar produk dengan fitur pencarian nama barang secara langsung.
- Penanda status otomatis (**Stok Menipis**, **Stok Habis**, **Nonaktif**).
- Form tambah dan ubah produk dengan **peringatan otomatis** jika harga jual lebih rendah dari harga modal.
- Fitur **Restok** yang menambah jumlah stok sekaligus memperbarui harga modal terbaru dan mencatat riwayat restok dalam satu transaksi database.
- Fitur nonaktifkan dan aktifkan kembali produk tanpa menghapus riwayat transaksi lama.

## 2. Daftar File, Class, Variabel Penting, dan Fungsi
| File | Class | Variabel / Fungsi Penting |
| :--- | :--- | :--- |
| `lib/models/produk.dart` | `Produk` | `id`, `nama`, `hargaModal`, `hargaJual`, `stok`, `stokMinimum`, `aktif`, `isStokMenipis`, `fromMap()`, `toMap()`, `copyWith()` |
| `lib/models/restok.dart` | `Restok` | `id`, `idProduk`, `tanggal`, `jumlah`, `hargaModal` |
| `lib/database/produk_db.dart` | `ProdukDb` | `ambilSemuaProduk()`, `ambilStokMenipis()`, `tambahProduk()`, `ubahProduk()`, `ubahStatusAktif()`, `restokProduk()` |
| `lib/providers/produk_provider.dart` | `ProdukProvider` | `_semuaProduk`, `_stokMenipis`, `produkTerfilter`, `produkAktif`, `muatProduk()`, `validasiProduk()`, `tambahProduk()`, `ubahProduk()`, `restokProduk()` |
| `lib/screens/produk_screen.dart` | `ProdukScreen` | `_cariController`, `_bukaForm()`, `_bukaRestok()`, `_toggleStatus()` |
| `lib/screens/produk_form_screen.dart` | `ProdukFormScreen` | `_cekPeringatanHarga()`, `_simpan()` |
| `lib/widgets/restok_dialog.dart` | `RestokDialog` | `_simpanRestok()` |
| `lib/widgets/status_tampilan.dart` | `StatusLoading`, `StatusKosong`, `StatusError` | Widget bersama untuk kondisi memuat, kosong, dan gagal |

## 3. Alur Kerja Fitur (Dari Tombol Ditekan Sampai Data Tersimpan)
**Alur Restok Produk:**
1. Pengguna menekan tombol **Restok** pada kartu produk di `ProdukScreen` (atau mengetuk item stok menipis di `BerandaScreen`).
2. `RestokDialog` muncul menampilkan stok saat ini dan harga modal lama.
3. Pengguna mengisi **Jumlah Masuk** dan **Harga Modal Terbaru**, lalu menekan **Simpan Restok**.
4. `RestokDialog` memanggil `ProdukProvider.restokProduk()`.
5. `ProdukProvider` memvalidasi bahwa jumlah masuk > 0 dan harga modal >= 0.
6. `ProdukDb.restokProduk()` menjalankan `db.transaction` untuk memasukkan catatan ke tabel `restok` dan memperbarui kolom `stok` serta `harga_modal` di tabel `produk`.
7. `ProdukProvider.muatProduk()` dipanggil agar UI `ProdukScreen`, `KasirScreen`, dan `BerandaScreen` otomatis terbarui.

## 4. Penjelasan Potongan Kode Penting (Baris demi Baris)
Potongan `lib/database/produk_db.dart` fungsi `restokProduk`:
```dart
await db.transaction((txn) async {
  await txn.insert('restok', {
    'id_produk': idProduk,
    'tanggal': tanggal,
    'jumlah': jumlahMasuk,
    'harga_modal': hargaModalBaru,
  });

  await txn.rawUpdate(
    '''
    UPDATE produk
    SET stok = stok + ?, harga_modal = ?
    WHERE id = ?
    ''',
    [jumlahMasuk, hargaModalBaru, idProduk],
  );
});
```
- **Baris 1:** Membuka transaksi SQLite (`txn`). Jika salah satu perintah di dalamnya gagal, semua perubahan dibatalkan (*rollback*).
- **Baris 2–7:** Mencatat histori restok ke tabel `restok` agar pemilik tahu kapan dan berapa modal pembelian barang tersebut.
- **Baris 9–16:** Menambahkan stok lama dengan `jumlahMasuk` dan memperbarui `harga_modal` dengan `hargaModalBaru` pada produk terkait.

## 5. Alasan Memilih Cara Tersebut
- **Nonaktifkan (`aktif = 0`) alih-alih `DELETE`:** Karena tabel `item_penjualan` dan `restok` memiliki *foreign key* ke tabel `produk`. Jika produk dihapus permanen, riwayat transaksi lama akan rusak atau ditolak oleh SQLite.
- **Menyediakan `StatusLoading`, `StatusKosong`, dan `StatusError` terpisah:** Agar seluruh layar tim memiliki tampilan yang seragam dan kode tidak berulang.

## 6. Hubungan dengan Bagian Anggota Lain
- **Dengan Riski (Kasir):** `KasirScreen` mengambil daftar barang dari `ProdukProvider.produkAktif` sehingga produk yang dinonaktifkan Rio tidak muncul di Kasir.
- **Dengan Saya (Beranda):** `BerandaScreen` menampilkan `ProdukProvider.stokMenipis` dan memanggil `RestokDialog` milik saya saat pemilik mengetuk barang yang hampir habis.

## 7. Kendala yang Dialami
- *[Isi sesuai kendala nyata yang dialami Rio saat menjalankan atau menguji kode di laptop/HP masing-masing]*

## 8. Cara Menguji
1. Buka tab **Produk**, ketuk **+ Tambah**, coba simpan dengan nama kosong -> pastikan muncul pesan error.
2. Masukkan harga modal `5000` dan harga jual `4000` -> pastikan muncul kotak peringatan oranye.
3. Simpan produk dengan stok `2` dan stok minimum `5` -> pastikan muncul badge **Stok Menipis**.
4. Ketuk **Restok**, masukkan jumlah `10` dan modal `5200` -> pastikan stok menjadi `12` dan modal berubah.

## 9. Naskah Presentasi 2 Menit (Rio)
> "Selamat pagi/siang Bapak/Ibu Dosen dan teman-teman. Saya Rio, bertanggung jawab pada modul **Produk dan Restok**. Masalah utama pemilik warung adalah sering kehabisan stok tanpa sadar dan harga modal yang berubah-ubah saat kulakan. Di aplikasi Warungku, saya membuat halaman daftar produk dengan pencarian cepat dan penanda otomatis **Stok Menipis** jika stok kurang dari atau sama dengan stok minimum. Saat menambah produk, sistem juga langsung memberi peringatan jika harga jual lebih rendah dari harga modal agar pemilik tidak rugi. Untuk penambahan stok, fitur **Restok** menggunakan *database transaction* sehingga catatan riwayat restok dan pembaruan stok serta harga modal terbaru selalu tersimpan bersamaan secara aman. Selain itu, produk yang sudah tidak dijual cukup dinonaktifkan tanpa menghapus riwayat transaksi lama."

## 10. 10 Pertanyaan Dosen & Jawabannya (Rio)
1. **Mengapa produk tidak dihapus permanen dengan SQL `DELETE`?**  
   *Jawab:* Karena `id_produk` direferensikan oleh `item_penjualan` dan `restok` melalui *foreign key*. Menonaktifkan (`aktif = 0`) menjaga riwayat transaksi lama tetap utuh.
2. **Apa yang terjadi jika harga modal diubah saat restok? Apakah laba transaksi lama ikut berubah?**  
   *Jawab:* Tidak, karena transaksi lama menyimpan salinan `harga_modal` saat terjual di tabel `item_penjualan`.
3. **Kapan status "Stok Menipis" muncul?**  
   *Jawab:* Saat produk berstatus aktif dan `stok <= stok_minimum`.
4. **Mengapa `restokProduk` memakai `db.transaction`?**  
   *Jawab:* Agar `INSERT` ke tabel `restok` dan `UPDATE` ke tabel `produk` bersifat atomik; jika satu gagal, keduanya dibatalkan.
5. **Bagaimana cara mencegah input huruf atau angka negatif pada form harga?**  
   *Jawab:* Menggunakan `FilteringTextInputFormatter.digitsOnly` di UI dan pengecekan ulang di `ProdukProvider.validasiProduk()`.
6. **Apakah harga jual di bawah harga modal dilarang keras atau hanya diperingatkan?**  
   *Jawab:* Diperingatkan secara langsung dengan kotak oranye agar pemilik sadar berpotensi rugi, namun tetap bisa disimpan jika memang sedang promo/cuci gudang.
7. **Bagaimana UI tahu data berubah setelah dialog Restok ditutup?**  
   *Jawab:* `ProdukProvider.restokProduk()` memanggil `muatProduk()` lalu `notifyListeners()`, sehingga semua widget yang memantau `ProdukProvider` otomatis dibangun ulang.
8. **Apa fungsi `copyWith()` di model `Produk`?**  
   *Jawab:* Untuk membuat salinan objek `Produk` dengan mengubah sebagian field saja saat proses edit tanpa mengubah objek aslinya.
9. **Di mana letak query SQL untuk produk?**  
   *Jawab:* Seluruh query SQL berada di `lib/database/produk_db.dart`, terpisah dari `ProdukProvider` dan `ProdukScreen`.
10. **Mengapa `StatusLoading`, `StatusKosong`, dan `StatusError` dibuat sebagai widget terpisah?**  
    *Jawab:* Supaya semua layar anggota tim bisa menggunakannya ulang dengan tampilan yang konsisten.

---

# BAGIAN 2: RISKI (Kasir, Keranjang, Transaksi, Riwayat, dan Struk)

## 1. Tugas dan Hasil Bagian Saya
Saya bertanggung jawab pada alur inti transaksi: **Kasir, Keranjang, Penyimpanan Transaksi, Riwayat, dan Struk**.
Hasil yang saya buat:
- Layar **Kasir** cepat: ketuk produk langsung masuk keranjang, ketuk lagi menambah jumlah, produk stok 0 tampil abu-abu dan tidak bisa dipilih.
- Panel total belanja besar yang selalu terlihat di bagian bawah layar.
- Keranjang & pembayaran: tambah/kurang/ketik manual/hapus item, metode **Tunai** (tombol Uang Pas, 10.000, 20.000, 50.000, 100.000, hitung kembalian otomatis) dan metode **Kasbon** (pilih atau tambah pelanggan baru).
- Konfirmasi sebelum menyimpan, proteksi tombol simpan agar tidak bisa ditekan dua kali, dan penyimpanan **1 database transaction**.
- Layar **Riwayat** (terbaru di atas, filter tanggal) dan layar **Struk**.

## 2. Daftar File, Class, Variabel Penting, dan Fungsi
| File | Class | Variabel / Fungsi Penting |
| :--- | :--- | :--- |
| `lib/models/keranjang_item.dart` | `KeranjangItem` | `produk`, `jumlah`, `subtotal` |
| `lib/models/penjualan.dart` | `Penjualan` | `id`, `tanggal`, `total`, `metode`, `uangDiterima`, `kembalian`, `idPelanggan`, `namaPelanggan` |
| `lib/models/item_penjualan.dart` | `ItemPenjualan` | `idPenjualan`, `idProduk`, `namaProduk`, `jumlah`, `hargaModal`, `hargaJual`, `subtotal` |
| `lib/database/penjualan_db.dart` | `PenjualanDb` | `simpanTransaksi()`, `ambilRiwayat()`, `ambilDetailPenjualan()` |
| `lib/providers/kasir_provider.dart` | `KasirProvider` | `_keranjang`, `_sedangMenyimpan`, `totalBelanja`, `tambahKeKeranjang()`, `ubahJumlah()`, `simpanTransaksi()` |
| `lib/providers/riwayat_provider.dart` | `RiwayatProvider` | `_daftarTransaksi`, `_tanggalFilter`, `muatRiwayat()`, `ambilDetail()` |
| `lib/screens/kasir_screen.dart` | `KasirScreen`, `_SheetPembayaran` | `_ketukProduk()`, `_bukaKeranjangPembayaran()`, `_konfirmasiDanSimpan()` |
| `lib/screens/riwayat_screen.dart` | `RiwayatScreen` | `_pilihTanggal()` |
| `lib/screens/struk_screen.dart` | `StrukScreen` | `_muatDetail()` |

## 3. Alur Kerja Fitur (Dari Tombol Ditekan Sampai Data Tersimpan)
1. Di `KasirScreen`, pengguna mengetuk produk -> `KasirProvider.tambahKeKeranjang()` mengecek apakah stok masih cukup, lalu menambah item ke `_keranjang`.
2. Pengguna mengetuk tombol **Bayar** di panel bawah -> terbuka `_SheetPembayaran`.
3. Pengguna memilih metode **Tunai** (mengisi nominal atau menekan tombol cepat seperti `Uang Pas`) atau **Kasbon** (memilih pelanggan).
4. Pengguna menekan **Simpan Transaksi** -> muncul dialog konfirmasi.
5. Setelah dikonfirmasi, `KasirProvider.simpanTransaksi()` mengunci state `_sedangMenyimpan = true`, memvalidasi input, lalu memanggil `PenjualanDb.simpanTransaksi()`.
6. Di dalam `db.transaction`, database mengecek stok terbaru, menyimpan ke `penjualan`, menyimpan semua item ke `item_penjualan`, dan mengurangi stok di `produk`.
7. Keranjang dikosongkan, seluruh provider terkait dimuat ulang, dan aplikasi langsung membuka `StrukScreen`.

## 4. Penjelasan Potongan Kode Penting (Baris demi Baris)
Potongan `lib/database/penjualan_db.dart` pada `simpanTransaksi`:
```dart
return await db.transaction<int>((txn) async {
  for (final item in items) {
    final rows = await txn.query(
      'produk',
      columns: ['stok', 'nama'],
      where: 'id = ?',
      whereArgs: [item.produk.id],
    );
    final stokTersedia = rows.first['stok'] as int;
    if (stokTersedia < item.jumlah) {
      throw Exception('Stok ${item.produk.nama} tidak mencukupi (tersisa $stokTersedia).');
    }
  }
  final idPenjualan = await txn.insert('penjualan', penjualan.toMap());
  for (final item in items) {
    await txn.insert('item_penjualan', {
      'id_penjualan': idPenjualan,
      'id_produk': item.produk.id,
      'nama_produk': item.produk.nama,
      'jumlah': item.jumlah,
      'harga_modal': item.produk.hargaModal,
      'harga_jual': item.produk.hargaJual,
    });
    await txn.rawUpdate('UPDATE produk SET stok = stok - ? WHERE id = ?', [item.jumlah, item.produk.id]);
  }
  return idPenjualan;
});
```
- **Baris 2–12:** Mengecek ulang stok aktual di database untuk mencegah penjualan melebihi stok.
- **Baris 14:** Menyimpan header transaksi ke `penjualan` dan mengambil `idPenjualan` yang baru dibuat.
- **Baris 15–25:** Menyimpan *snapshot* nama, harga modal, dan harga jual ke `item_penjualan`, lalu mengurangi stok barang di `produk`.

## 5. Alasan Memilih Cara Tersebut
- **Menyimpan `nama_produk`, `harga_modal`, dan `harga_jual` di `item_penjualan`:** Agar jika di masa depan harga barang naik atau nama barang diubah, struk dan laporan transaksi lama tidak ikut berubah.
- **Memakai `_sedangMenyimpan`:** Mencegah transaksi tersimpan ganda jika pengguna mengetuk tombol simpan dua kali dengan cepat.

## 6. Hubungan dengan Bagian Anggota Lain
- **Dengan Saya (Navigasi):** `MainNavigationScreen` memakai `IndexedStack`, sehingga keranjang saya tidak hilang saat pengguna berpindah ke menu lain.
- **Dengan Kevin (Kasbon):** Saat metode Kasbon dipilih, saya memakai `KasbonProvider` dan `TambahPelangganDialog` milik Kevin.

## 7. Kendala yang Dialami
- *[Isi sesuai kendala nyata yang dialami Riski saat menjalankan atau menguji kode di laptop/HP masing-masing]*

## 8. Cara Menguji
1. Di **Kasir**, ketuk 3 barang berbeda, lalu pindah ke tab **Produk** dan kembali lagi ke **Kasir** -> pastikan isi keranjang tetap ada.
2. Coba ketuk produk berstok 0 -> pastikan tidak bisa dipilih.
3. Pilih **Tunai**, tekan **50.000**, simpan -> pastikan kembalian benar, stok berkurang, dan struk tampil.

## 9. Naskah Presentasi 2 Menit (Riski)
> "Selamat pagi/siang Bapak/Ibu Dosen dan teman-teman. Saya Riski, bertanggung jawab pada fitur **Kasir, Transaksi, Riwayat, dan Struk**. Target utama fitur ini adalah mempercepat pelayanan warung sehingga transaksi 3 barang dapat selesai di bawah 30 detik. Di layar Kasir, pemilik warung cukup mengetuk produk untuk menambahkannya ke keranjang, sementara barang yang stoknya habis otomatis berwarna abu-abu dan tidak bisa dipilih. Total belanja selalu tampil besar di bagian bawah. Saat pembayaran Tunai, tersedia tombol cepat seperti Uang Pas dan pecahan Rp10.000 hingga Rp100.000 dengan kembalian otomatis. Semua proses penyimpanan—mulai dari pencatatan penjualan, detail item, hingga pengurangan stok—dijalankan dalam satu *database transaction* agar data selalu konsisten, lalu langsung menampilkan struk."

## 10. 10 Pertanyaan Dosen & Jawabannya (Riski)
1. **Mengapa harga jual dan harga modal disimpan ulang di `item_penjualan`?**  
   *Jawab:* Sebagai *snapshot* historis agar perubahan harga produk di kemudian hari tidak mengubah nilai transaksi dan laba masa lalu.
2. **Bagaimana cara memastikan keranjang tidak hilang saat pindah tab?**  
   *Jawab:* `KasirProvider` diletakkan di root `MultiProvider`, dan `MainNavigationScreen` memakai `IndexedStack`.
3. **Bagaimana cara mencegah tombol simpan ditekan dua kali?**  
   *Jawab:* Menggunakan flag `_sedangMenyimpan` di `KasirProvider`; saat `true`, tombol dinonaktifkan dan pemanggilan ulang ditolak.
4. **Apa yang terjadi jika stok di database kurang saat tombol simpan ditekan?**  
   *Jawab:* `PenjualanDb.simpanTransaksi()` melempar `Exception` di dalam transaksi, sehingga tidak ada data yang tersimpan dan pesan error tampil.
5. **Mengapa `item_penjualan` memakai `ON DELETE CASCADE` terhadap `penjualan`?**  
   *Jawab:* Agar jika suatu saat header penjualan dihapus, detail itemnya ikut terhapus otomatis.
6. **Bagaimana cara mengurutkan riwayat agar transaksi terbaru di atas?**  
   *Jawab:* Menggunakan `ORDER BY p.tanggal DESC, p.id DESC` pada query `ambilRiwayat()`.
7. **Mengapa di `ambilRiwayat()` memakai `LEFT JOIN pelanggan` bukan `INNER JOIN`?**  
   *Jawab:* Karena transaksi tunai memiliki `id_pelanggan = NULL`; jika pakai `INNER JOIN`, transaksi tunai tidak akan ikut tampil.
8. **Bagaimana cara pengguna mengetik jumlah barang secara manual di keranjang?**  
   *Jawab:* Dengan mengetuk kotak angka jumlah pada item keranjang, lalu mengisi angka baru di dialog yang muncul.
9. **Apakah pembayaran kasbon di kasir meminta input uang diterima?**  
   *Jawab:* Tidak, saat metode `kasbon` dipilih, `uang_diterima` dan `kembalian` otomatis bernilai `0`.
10. **Dari mana `StrukScreen` mendapatkan nama pelanggan untuk transaksi kasbon?**  
    *Jawab:* Dari hasil `LEFT JOIN` tabel `pelanggan` pada `PenjualanDb.ambilDetailPenjualan()`.

---

# BAGIAN 3: KEVIN (Pelanggan, Kasbon, Pembayaran Utang, dan Laporan)

## 1. Tugas dan Hasil Bagian Saya
Saya bertanggung jawab pada modul **Pelanggan, Kasbon, Pembayaran Utang, dan Laporan Keuangan**.
Hasil yang saya buat:
- Daftar pelanggan diurutkan otomatis dari **sisa utang terbesar** beserta fitur pencarian.
- Halaman detail kasbon (bisa diakses dalam 2 ketukan: tab Kasbon -> ketuk nama pelanggan) berisi sisa utang, daftar belanja kasbon, riwayat pembayaran, serta tombol **Bayar Sebagian** dan **Lunasi**.
- Layar **Laporan** dengan filter **Hari Ini**, **7 Hari**, **Bulan Ini**, dan **Rentang Tanggal**.
- Perhitungan terpisah antara **Omzet**, **Modal Barang Terjual**, **Laba Kotor**, **Penjualan Tunai**, **Kasbon Baru**, **Pembayaran Kasbon**, dan **Total Uang Diterima**, plus daftar **5 Produk Terlaris**.

## 2. Daftar File, Class, Variabel Penting, dan Fungsi
| File | Class | Variabel / Fungsi Penting |
| :--- | :--- | :--- |
| `lib/models/pelanggan.dart` | `Pelanggan`, `RingkasanKasbon` | `id`, `nama`, `noHp`, `totalKasbon`, `totalBayar`, `sisaUtang` |
| `lib/models/bayar_kasbon.dart` | `BayarKasbon` | `id`, `idPelanggan`, `tanggal`, `nominal` |
| `lib/models/laporan.dart` | `RingkasanLaporan`, `ProdukTerlaris` | `omzet`, `modalTerjual`, `labaKotor`, `uangDiterima`, `totalTerjual` |
| `lib/database/kasbon_db.dart` | `KasbonDb` | `ambilDaftarKasbon()`, `tambahPelanggan()`, `ambilDetailKasbon()`, `bayarKasbon()` |
| `lib/database/laporan_db.dart` | `LaporanDb` | `ambilRingkasanLaporan()`, `ambilLimaProdukTerlaris()` |
| `lib/providers/kasbon_provider.dart` | `KasbonProvider` | `kasbonTerfilter`, `totalKasbonBelumLunas`, `muatKasbon()`, `bayarKasbon()` |
| `lib/providers/laporan_provider.dart` | `LaporanProvider` | `periode`, `ringkasan`, `produkTerlaris`, `pilihPeriode()`, `muatLaporan()` |
| `lib/screens/kasbon_screen.dart` | `KasbonScreen` | Menampilkan daftar kasbon terurut utang terbesar |
| `lib/screens/detail_kasbon_screen.dart` | `DetailKasbonScreen` | `_bukaDialogBayarSebagian()`, `_konfirmasiLunasi()`, `_prosesBayar()` |
| `lib/screens/laporan_screen.dart` | `LaporanScreen` | `_pilihRentangTanggal()` |
| `lib/widgets/tambah_pelanggan_dialog.dart` | `TambahPelangganDialog` | Dialog bersama tambah pelanggan baru |

## 3. Alur Kerja Fitur (Dari Tombol Ditekan Sampai Data Tersimpan)
**Alur Pembayaran Kasbon:**
1. Pengguna membuka tab **Kasbon** dan mengetuk nama pelanggan -> masuk ke `DetailKasbonScreen`.
2. Pengguna menekan **Bayar Sebagian** (isi nominal) atau **Lunasi** (konfirmasi seluruh sisa utang).
3. `KasbonProvider.bayarKasbon()` memeriksa bahwa `nominal > 0` dan `nominal <= sisaUtangSaatIni`.
4. `KasbonDb.bayarKasbon()` menyimpan data ke tabel `bayar_kasbon`.
5. `KasbonProvider.muatKasbon()` dan `LaporanProvider.muatLaporan()` dipanggil agar sisa utang dan total uang diterima di laporan langsung terbarui.

## 4. Penjelasan Potongan Kode Penting (Baris demi Baris)
Potongan `lib/database/laporan_db.dart` pada `ambilRingkasanLaporan`:
```dart
final labaKotor = KalkulatorWarung.hitungLabaKotor(omzet, modalTerjual);
final uangDiterima = penjualanTunai + pembayaranKasbon;
```
- **Baris 1:** Laba kotor dihitung dari seluruh `omzet` (penjualan tunai + penjualan kasbon) dikurangi `modalTerjual` (jumlah `harga_modal x jumlah` dari `item_penjualan`).
- **Baris 2:** Uang tunai yang benar-benar masuk ke laci kasir adalah `penjualanTunai` ditambah `pembayaranKasbon`. Pembayaran kasbon **tidak** ditambahkan ke `omzet` agar tidak terjadi penghitungan omzet ganda.

## 5. Alasan Memilih Cara Tersebut
- **Menghitung sisa kasbon langsung dari selisih total belanja kasbon dan total bayar:** Menghindari ketidaksinkronan data karena tidak perlu menyimpan kolom `sisa_utang` terpisah yang rawan tidak ter-update.
- **Subquery pada `ambilDaftarKasbon()`:** Memungkinkan SQLite langsung mengurutkan pelanggan dari sisa utang terbesar dengan `ORDER BY (total_kasbon - total_bayar) DESC`.

## 6. Hubungan dengan Bagian Anggota Lain
- **Dengan Riski (Kasir):** Riski menggunakan `KasbonProvider` dan `TambahPelangganDialog` saat kasir memilih metode Kasbon, serta `DetailKasbonScreen` milik saya dapat membuka `StrukScreen` milik Riski saat item belanja kasbon diketuk.
- **Dengan Saya (Beranda):** `BerandaScreen` menampilkan `KasbonProvider.totalKasbonBelumLunas` dan `LaporanDb` untuk ringkasan hari ini.

## 7. Kendala yang Dialami
- *[Isi sesuai kendala nyata yang dialami Kevin saat menjalankan atau menguji kode di laptop/HP masing-masing]*

## 8. Cara Menguji
1. Buka tab **Kasbon**, pastikan pelanggan dengan utang terbesar berada di urutan paling atas.
2. Ketuk pelanggan -> tekan **Bayar Sebagian**, coba masukkan angka lebih besar dari sisa utang -> pastikan ditolak dengan pesan error.
3. Masukkan nominal valid -> pastikan sisa utang berkurang dan riwayat pembayaran muncul.
4. Buka tab **Laporan** -> cek bahwa **Pembayaran Kasbon** menambah **Total Uang Diterima**, tetapi tidak menambah **Omzet**.

## 9. Naskah Presentasi 2 Menit (Kevin)
> "Selamat pagi/siang Bapak/Ibu Dosen dan teman-teman. Saya Kevin, bertanggung jawab pada modul **Kasbon dan Laporan**. Sebelumnya pemilik warung mencatat kasbon secara manual di buku dan kesulitan memisahkan uang modal dengan keuntungan. Di menu Kasbon, pelanggan otomatis diurutkan dari utang terbesar sehingga pemilik bisa melihat sisa utang tiap pelanggan hanya dalam dua ketukan, lengkap dengan daftar belanjanya dan tombol bayar sebagian atau lunasi. Di menu Laporan, pemilik dapat melihat laporan harian, 7 hari, bulanan, hingga rentang tanggal tertentu. Laporan memisahkan dengan jelas antara omzet, modal barang terjual, laba kotor, serta total uang tunai yang diterima termasuk dari pelunasan kasbon, ditambah daftar 5 produk terlaris."

## 10. 10 Pertanyaan Dosen & Jawabannya (Kevin)
1. **Mengapa pembayaran kasbon tidak menambah omzet di Laporan?**  
   *Jawab:* Karena omzetnya sudah dicatat saat transaksi penjualan kasbon terjadi. Jika dihitung lagi saat bayar utang, omzet akan tercatat dua kali.
2. **Bagaimana rumus Total Uang Diterima di Laporan?**  
   *Jawab:* `penjualan_tunai + pembayaran_kasbon`.
3. **Bagaimana cara memastikan pembayaran kasbon tidak melebihi sisa utang?**  
   *Jawab:* Divalidasi di `KasbonProvider.bayarKasbon()` dengan syarat `nominal > 0` dan `nominal <= sisaUtangSaatIni`.
4. **Dari mana nilai Modal Barang Terjual diambil?**  
   *Jawab:* Dari penjumlahan `harga_modal * jumlah` pada tabel `item_penjualan` dalam rentang tanggal laporan.
5. **Bagaimana cara mengurutkan pelanggan dari utang terbesar?**  
   *Jawab:* Menggunakan `ORDER BY (total_kasbon - total_bayar) DESC` di `KasbonDb.ambilDaftarKasbon()`.
6. **Apa tujuan adanya `KalkulatorWarung.hitungSisaKasbon`?**  
   *Jawab:* Untuk memusatkan rumus perhitungan dan memastikan sisa utang tidak pernah bernilai negatif.
7. **Bagaimana cara menghitung 5 produk terlaris?**  
   *Jawab:* Menggunakan `GROUP BY id_produk, nama_produk`, diurutkan `ORDER BY total_terjual DESC`, dan dibatasi `LIMIT 5`.
8. **Apa yang terjadi jika pengguna memilih filter "7 Hari"?**  
   *Jawab:* `LaporanProvider` menghitung rentang dari 6 hari sebelum hari ini pukul `00:00:00` sampai hari ini pukul `23:59:59`.
9. **Mengapa `DetailKasbonScreen` bisa membuka Struk?**  
   *Jawab:* Karena setiap baris belanja kasbon menyimpan `id_penjualan`, sehingga saat diketuk cukup memanggil `StrukScreen(idPenjualan: p.id!)`.
10. **Apakah pelanggan baru bisa ditambahkan langsung dari layar Kasir?**  
    *Jawab:* Ya, lewat `TambahPelangganDialog` yang sama-sama memanggil `KasbonProvider.tambahPelanggan()`.

---

# BAGIAN 4: SAYA (Setup Proyek, Database, Tema, Navigasi, Integrasi, dan Beranda)

## 1. Tugas dan Hasil Bagian Saya
Saya bertindak sebagai koordinator teknis yang menyiapkan fondasi proyek: `DatabaseHelper` (6 tabel + *foreign key*), utilitas `Formatters` dan `KalkulatorWarung`, tema Material 3 hijau, navigasi bawah 5 menu (`MainNavigationScreen` dengan `IndexedStack`), data contoh (`SeedData`: 20 produk, 4 pelanggan, 15 transaksi), unit test, serta layar **Beranda**.

## 2. Alur Kerja Beranda (`lib/screens/beranda_screen.dart`)
- Menampilkan nama warung **Warungku** dan tanggal hari ini.
- Menyediakan tombol besar **Transaksi Baru** yang langsung memindahkan tab aktif ke **Kasir**, serta tombol menuju **Riwayat Transaksi**.
- Menampilkan 4 kartu ringkasan: **Omzet Hari Ini**, **Laba Kotor Hari Ini**, **Transaksi Hari Ini**, dan **Total Kasbon Aktif**.
- Menampilkan daftar **Stok Menipis**; jika diketuk langsung membuka `RestokDialog`.

## 3. Naskah Presentasi 2 Menit (Saya)
> "Selamat pagi/siang Bapak/Ibu Dosen. Saya selaku koordinator menyiapkan fondasi proyek **Warungku**, mulai dari arsitektur folder, skema database SQLite dengan 6 tabel berelasi *foreign key*, tema Material 3, navigasi bawah 5 menu, hingga layar **Beranda**. Kami menggunakan `IndexedStack` agar keranjang belanja di Kasir tidak hilang saat berpindah menu. Di layar Beranda, pemilik warung dapat langsung melihat kondisi warung hari ini dalam sekali pandang: omzet, laba kotor, jumlah transaksi, total kasbon aktif, serta daftar barang yang stoknya menipis yang bisa langsung di-restok dengan satu ketukan."
