# Kas Masjid: aplikasi Android (Flutter)

Pencatatan kas masjid/musala yang berjalan offline. Data tersimpan di HP (SQLite), tanpa akun dan tanpa server.

## Fitur

| Gratis | Pro |
|---|---|
| Catat uang masuk, keluar, pindah antar pos | Pos dana tanpa batas (gratis: 3 pos aktif) |
| 3 pos dana (Operasional, Pembangunan, Anak Yatim) | Mode TV untuk layar masjid / Android TV |
| Rekap kotak Jumat (beberapa kotak dijumlah) | Zakat fitrah: muzakki, uang/beras, penyaluran per asnaf |
| Foto nota pada pengeluaran | Qurban: peserta, kelompok sapi 1/7, setoran cicilan |
| Laporan bulanan berbentuk gambar, kirim ke WhatsApp | Laporan PDF (dengan kolom tanda tangan) dan CSV |
| Cadangkan dan pulihkan data (file JSON) | Laporan tahunan, logo masjid di laporan tanpa tanda air |

## Struktur kode

- `lib/repo.dart`: database SQLite, data dimuat ke memori, cadangan JSON
- `lib/pro.dart`: Google Play Billing (langganan + sekali beli)
- `lib/ekspor.dart`: PDF dan CSV
- `lib/screens/`: beranda, catat, transaksi, laporan, tv, zakat, qurban, lainnya, pro_page, profil
- `tools/buat_ikon.py`: membuat ikon, banner TV, grafis Play Store ke `grafis/`
- `tools/siapkan_android.py`: dijalankan di GitHub Actions setelah `flutter create`

## Build

Sama seperti Tebak-Tebakan: folder `android/` dibuat di GitHub Actions, jadi komputer tidak perlu Flutter.

1. Buat repo GitHub baru (privat), lalu push folder ini.
2. Isi secret `KEYSTORE_PASSWORD` (dan opsional `KEY_ALIAS`), jalankan workflow **Buat kunci upload (sekali saja)**.
   Unduh artifact `kunci-upload-RAHASIA`, simpan file `.jks` di tempat aman, lalu isi secret `KEYSTORE_BASE64`
   dengan isi `KEYSTORE_BASE64.txt`.
3. Setiap push ke `main` menjalankan **Build APK**. Hasil: `kas-masjid-apk` (coba di HP) dan `kas-masjid-aab` (Play Console).

ID aplikasi: `com.artszho.kas_masjid` (dari `--org com.artszho --project-name kas_masjid`).

## Produk di Play Console (Monetisasi > Produk)

Harus dibuat setelah AAB pertama diunggah ke jalur testing.

| Jenis | ID produk | Base plan / harga | Catatan |
|---|---|---|---|
| Langganan | `kasmasjid_pro` | base plan `bulanan`: P1M, Rp15.000 | Tambah penawaran uji coba gratis 7 hari |
| | | base plan `tahunan`: P1Y, Rp120.000 | Tambah penawaran uji coba gratis 7 hari |
| Produk sekali beli | `kasmasjid_pro_selamanya` | Rp299.000 | |

Aplikasi otomatis memilih penawaran uji coba bila pengguna masih berhak. Status Pro diperiksa ulang ke
Google Play setiap aplikasi dibuka; bila offline, status terakhir dipakai.

Untuk menguji pembelian: tambahkan akun Gmail di **Setelan > Penguji lisensi**, pasang aplikasi dari jalur
internal testing. Di build debug ada sakelar "Uji Pro" di menu Lainnya.

## Catatan

- Verifikasi pembelian dilakukan di HP (tanpa server). Cukup untuk awal; bila pembajakan jadi masalah,
  tambahkan verifikasi server lewat Google Play Developer API.
- Zakat fitrah dan qurban dicatat terpisah dari buku kas.
- Mode TV: dibuka dari ikon TV di beranda atau menu Lainnya; ketuk dua kali / tombol kembali untuk keluar.
  Aplikasi juga muncul di launcher Android TV.
