// Screenshot Play Store otomatis di emulator (workflow "Screenshot emulator").
//
// Mengisi data contoh satu masjid, menyalakan Pro, lalu memotret layar-layar utama.
// Hasil: artifact "screenshot-playstore".
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:kas_masjid/main.dart';
import 'package:kas_masjid/repo.dart';

late final IntegrationTestWidgetsFlutterBinding binding;
final laporan = <String>[];
var siapFoto = false;
var nomor = 0;

Future<void> jeda(WidgetTester t, [int ms = 900]) async {
  final batas = DateTime.now().add(Duration(milliseconds: ms));
  while (DateTime.now().isBefore(batas)) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> foto(WidgetTester t, String nama) async {
  FocusManager.instance.primaryFocus?.unfocus();
  if (!siapFoto) {
    await binding.convertFlutterSurfaceToImage();
    siapFoto = true;
  }
  await jeda(t, 1200);
  nomor++;
  await binding.takeScreenshot('${nomor.toString().padLeft(2, '0')}-$nama');
  laporan.add('OK  $nama');
}

Future<void> tungguAda(WidgetTester t, Finder f, {int detik = 20}) async {
  final batas = DateTime.now().add(Duration(seconds: detik));
  while (f.evaluate().isEmpty) {
    if (DateTime.now().isAfter(batas)) throw TestFailure('Tidak ketemu: $f');
    await t.pump(const Duration(milliseconds: 200));
  }
}

Future<void> ketuk(WidgetTester t, Finder f) async {
  await tungguAda(t, f);
  await t.tap(f.hitTestable().first);
  await jeda(t);
}

/// Satu langkah gagal tidak menghentikan langkah lain.
Future<void> langkah(String nama, Future<void> Function() f) async {
  // ignore: avoid_print
  print('LANGKAH mulai: $nama');
  try {
    await f().timeout(const Duration(minutes: 2));
  } catch (e) {
    laporan.add('GAGAL  $nama: $e');
  }
  // ignore: avoid_print
  print('LANGKAH selesai: $nama');
}

DateTime hari(int mundur) {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day).subtract(Duration(days: mundur));
}

Future<void> isiData() async {
  final r = Repo.i;
  if (r.trx.isNotEmpty) return;
  await r.simpanProfil(nama: 'Masjid Al-Ikhlas', alamat: 'Jl. Melati No. 12, Sukamaju');
  await r.simpanTeksBerjalan(
      'Kajian Ahad pagi ba\'da Subuh bersama Ust. Hasan · Infaq pembangunan menara masih dibuka · Jazakumullah khairan');
  int idPos(String nama) => r.pos.firstWhere((p) => p.nama.startsWith(nama)).id;
  final ops = idPos('Operasional');
  final bangun = idPos('Pembangunan');
  final yatim = idPos('Anak Yatim');

  Future<void> catat(int mundur, bool masuk, int nominal, int pos, String ket) =>
      r.simpanTrx(tanggal: hari(mundur), masuk: masuk, nominal: nominal, posId: pos, ket: ket);

  await catat(95, true, 18500000, ops, 'Saldo awal kas operasional');
  await catat(95, true, 42000000, bangun, 'Saldo awal dana pembangunan');
  await catat(95, true, 6500000, yatim, 'Saldo awal santunan yatim');

  // Kotak Jumat setiap pekan, bulan-bulan terakhir.
  final kotak = [3150000, 2875000, 3420000, 2990000, 3610000, 3080000, 2760000, 3345000, 3905000, 3120000, 2980000, 3270000, 3540000];
  final now = DateTime.now();
  var jumat = DateTime(now.year, now.month, now.day);
  while (jumat.weekday != DateTime.friday) {
    jumat = jumat.subtract(const Duration(days: 1));
  }
  for (var i = 0; i < kotak.length; i++) {
    final m = now.difference(jumat).inDays + i * 7;
    await catat(m, true, kotak[i], ops, 'Infaq kotak Jumat');
    if (i % 2 == 0) await catat(m, true, 750000 + i * 25000, yatim, 'Kotak amal anak yatim');
  }
  // Pengeluaran rutin per bulan.
  for (final m in [3, 33, 63, 90]) {
    await catat(m, false, 1250000, ops, 'Listrik dan air PDAM');
    await catat(m + 1, false, 2000000, ops, 'Honor marbot');
    await catat(m + 2, false, 1500000, ops, 'Honor imam dan khatib');
    await catat(m + 5, false, 450000, ops, 'Alat kebersihan');
  }
  await catat(40, false, 3500000, ops, 'Servis sound system');
  await catat(20, false, 850000, ops, 'Konsumsi kajian Ahad');
  // Pembangunan menara.
  await catat(70, true, 25000000, bangun, 'Wakaf Bpk. H. Sulaiman');
  await catat(45, true, 12500000, bangun, 'Donasi pembangunan menara');
  await catat(30, false, 18750000, bangun, 'Besi dan semen menara');
  await catat(12, false, 9600000, bangun, 'Upah tukang pekan ke-3');
  await catat(6, true, 5000000, bangun, 'Hamba Allah');
  // Santunan yatim.
  await catat(25, false, 4200000, yatim, 'Santunan 14 anak yatim');
  await catat(2, true, 1500000, yatim, 'Donasi majelis taklim');

  // Zakat fitrah tahun ini.
  final th = now.year;
  final muzakki = [
    ('Kel. Bpk. Ahmad', 5, false),
    ('Kel. Ibu Siti Aminah', 4, true),
    ('Kel. Bpk. Rahmat', 6, false),
    ('Kel. Bpk. Hendra', 3, false),
    ('Kel. Ibu Fatimah', 2, true),
    ('Kel. Bpk. Yusuf', 4, false),
    ('Kel. Bpk. Dedi', 5, true),
    ('Kel. Bpk. Agus', 3, false),
  ];
  for (var i = 0; i < muzakki.length; i++) {
    final (nama, jiwa, beras) = muzakki[i];
    await r.simpanMuzakki(
        tahun: th, nama: nama, jiwa: jiwa, beras: beras,
        uang: beras ? 0 : jiwa * r.fitrahUang, kg: beras ? jiwa * r.fitrahKg : 0, tanggal: hari(10 - i));
  }
  await r.simpanPenyaluran(tahun: th, nama: 'Ibu Sumarni', golongan: 'Fakir', uang: 180000, kg: 10, tanggal: hari(2));
  await r.simpanPenyaluran(tahun: th, nama: 'Bpk. Karyo', golongan: 'Miskin', uang: 135000, kg: 7.5, tanggal: hari(2));
  await r.simpanPenyaluran(tahun: th, nama: 'Panitia zakat', golongan: 'Amil', uang: 90000, kg: 0, tanggal: hari(1));

  // Qurban tahun ini.
  final qurban = [
    ('Bpk. Ahmad', 'Sapi', 'Sapi 1', 3000000, 3000000),
    ('Bpk. Rahmat', 'Sapi', 'Sapi 1', 3000000, 3000000),
    ('Ibu Siti Aminah', 'Sapi', 'Sapi 1', 3000000, 2000000),
    ('Bpk. Hendra', 'Sapi', 'Sapi 1', 3000000, 3000000),
    ('Bpk. Yusuf', 'Sapi', 'Sapi 1', 3000000, 1500000),
    ('Bpk. Dedi', 'Sapi', 'Sapi 1', 3000000, 3000000),
    ('Bpk. Agus', 'Sapi', 'Sapi 1', 3000000, 3000000),
    ('Bpk. Sulaiman', 'Kambing', '', 3500000, 3500000),
    ('Ibu Fatimah', 'Kambing', '', 3500000, 2500000),
  ];
  for (final (nama, hewan, kel, harga, bayar) in qurban) {
    await r.simpanQurban(tahun: th, nama: nama, hewan: hewan, kelompok: kel, harga: harga, dibayar: bayar);
  }

  // Pro aktif agar fitur lengkap tampil.
  await r.pref.setBool('pro', true);
  await r.pref.setString('pro_jenis', 'kode');
}

void main() {
  binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('screenshot Play Store', timeout: const Timeout(Duration(minutes: 20)), (t) async {
    // ignore: avoid_print
    print('LANGKAH mulai: siapkan data');
    await initializeDateFormatting('id_ID');
    await Repo.i.buka();
    await isiData();
    // ignore: avoid_print
    print('LANGKAH selesai: siapkan data (${Repo.i.trx.length} transaksi)');
    await t.pumpWidget(const KasMasjidApp());
    await jeda(t, 2500);

    await langkah('beranda', () async {
      await tungguAda(t, find.text('Saldo kas'));
      await foto(t, 'beranda');
    });

    await langkah('catat', () async {
      await ketuk(t, find.text('Uang masuk'));
      await foto(t, 'catat-uang-masuk');
      await t.pageBack();
      await jeda(t);
    });

    await langkah('kotak jumat', () async {
      await ketuk(t, find.text('Kotak Jumat'));
      await foto(t, 'kotak-jumat');
      await t.pageBack();
      await jeda(t);
    });

    await langkah('transaksi', () async {
      await ketuk(t, find.text('Transaksi'));
      await foto(t, 'transaksi');
    });

    await langkah('laporan', () async {
      await ketuk(t, find.text('Laporan'));
      await foto(t, 'laporan-bulanan');
    });

    await langkah('lainnya', () async {
      await ketuk(t, find.text('Lainnya'));
      await foto(t, 'lainnya');
    });

    await langkah('zakat', () async {
      await ketuk(t, find.text('Zakat fitrah'));
      await foto(t, 'zakat-penerimaan');
      await ketuk(t, find.text('Penyaluran'));
      await foto(t, 'zakat-penyaluran');
      await t.pageBack();
      await jeda(t);
    });

    await langkah('qurban', () async {
      await ketuk(t, find.text('Qurban'));
      await foto(t, 'qurban');
      await t.pageBack();
      await jeda(t);
    });

    await langkah('pro', () async {
      await ketuk(t, find.textContaining('Kas Masjid Pro'));
      await foto(t, 'pro');
      await t.pageBack();
      await jeda(t);
    });

    // Mode TV terakhir karena memutar layar ke landscape.
    await langkah('mode tv', () async {
      await ketuk(t, find.text('Mode TV'));
      await jeda(t, 3000);
      await foto(t, 'mode-tv');
    });

    binding.reportData = {...?binding.reportData, 'laporan': laporan};
  });
}
