import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import 'repo.dart';
import 'util.dart';

final _hijau = PdfColor.fromInt(0xFF0F766E);

/// Font bawaan PDF hanya berisi huruf Latin: buang karakter lain (emoji dsb.) agar tidak rusak.
String _aman(String s) => s.replaceAll(RegExp(r'[^ -ÿ]'), '');

pw.Widget _kop(String judul) {
  final r = Repo.i;
  pw.ImageProvider? logo;
  final path = r.logo;
  if (path != null && File(path).existsSync()) logo = pw.MemoryImage(File(path).readAsBytesSync());
  return pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
    pw.Row(children: [
      if (logo != null) pw.Padding(padding: const pw.EdgeInsets.only(right: 10), child: pw.Image(logo, width: 46, height: 46)),
      pw.Expanded(
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text(_aman(r.namaMasjid), style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: _hijau)),
          if (r.alamat.isNotEmpty) pw.Text(_aman(r.alamat), style: const pw.TextStyle(fontSize: 10)),
        ]),
      ),
    ]),
    pw.SizedBox(height: 8),
    pw.Container(
      color: _hijau,
      padding: const pw.EdgeInsets.symmetric(vertical: 5),
      child: pw.Text(_aman(judul.toUpperCase()),
          textAlign: pw.TextAlign.center, style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold)),
    ),
    pw.SizedBox(height: 10),
  ]);
}

pw.Widget _ttd() => pw.Padding(
      padding: const pw.EdgeInsets.only(top: 30),
      child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceAround, children: [
        for (final j in ['Ketua', 'Bendahara'])
          pw.Column(children: [
            pw.Text(j, style: const pw.TextStyle(fontSize: 10)),
            pw.SizedBox(height: 50),
            pw.Text('(..............................)', style: const pw.TextStyle(fontSize: 10)),
          ]),
      ]),
    );

pw.Widget _tabel(List<String> kepala, List<List<String>> isi, {Set<int> kanan = const {}}) => pw.TableHelper.fromTextArray(
      headers: kepala,
      data: isi,
      headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
      cellStyle: const pw.TextStyle(fontSize: 9),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
      cellAlignments: {for (final k in kanan) k: pw.Alignment.centerRight},
      border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
    );

Future<void> _bagikan(pw.Document doc, String nama) async {
  await Printing.sharePdf(bytes: await doc.save(), filename: '$nama.pdf');
}

String _namaFile(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');

Future<void> bagikanPdfKas(String judul, DateTime mulai, DateTime akhir) async {
  final r = Repo.i;
  final rk = r.ringkasan(mulai, akhir);
  final daftar = r.trxPeriode(mulai, akhir);
  final total = Ringkasan();
  for (final s in rk.values) {
    total
      ..awal += s.awal
      ..masuk += s.masuk
      ..keluar += s.keluar;
  }
  final doc = pw.Document();
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(32),
    footer: (c) => pw.Align(
      alignment: pw.Alignment.centerRight,
      child: pw.Text('Halaman ${c.pageNumber}/${c.pagesCount}', style: const pw.TextStyle(fontSize: 8)),
    ),
    build: (c) => [
      _kop('Laporan kas - $judul'),
      _tabel(['Uraian', 'Jumlah'], [
        ['Saldo awal', rp(total.awal)],
        ['Total pemasukan', rp(total.masuk)],
        ['Total pengeluaran', rp(total.keluar)],
        ['Saldo akhir', rp(total.akhir)],
      ], kanan: {1}),
      pw.SizedBox(height: 12),
      pw.Text('Rincian per pos dana', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 4),
      _tabel(
        ['Pos', 'Saldo awal', 'Masuk', 'Keluar', 'Saldo akhir'],
        [
          for (final x in r.pos)
            if (!x.arsip || rk.containsKey(x.id))
              [
                _aman(x.nama),
                angka(rk[x.id]?.awal ?? 0),
                angka(rk[x.id]?.masuk ?? 0),
                angka(rk[x.id]?.keluar ?? 0),
                angka(rk[x.id]?.akhir ?? 0),
              ],
        ],
        kanan: {1, 2, 3, 4},
      ),
      pw.SizedBox(height: 12),
      pw.Text('Rincian transaksi', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 4),
      _tabel(
        ['Tanggal', 'Keterangan', 'Pos', 'Masuk', 'Keluar'],
        [
          for (final t in daftar)
            [
              tgl(t.tanggal),
              _aman(t.ket),
              _aman(r.namaPos(t.posId)),
              t.masuk ? angka(t.nominal) : '',
              t.masuk ? '' : angka(t.nominal),
            ],
        ],
        kanan: {3, 4},
      ),
      _ttd(),
    ],
  ));
  await _bagikan(doc, 'laporan_kas_${_namaFile(judul)}');
}

Future<void> bagikanCsvKas(String judul, DateTime mulai, DateTime akhir) async {
  final r = Repo.i;
  String sel(String s) => '"${s.replaceAll('"', '""')}"';
  final b = StringBuffer('Tanggal;Jenis;Pos;Keterangan;Nominal\n');
  for (final t in r.trxPeriode(mulai, akhir)) {
    b.writeln([
      t.tanggal.toIso8601String().substring(0, 10),
      t.masuk ? 'Masuk' : 'Keluar',
      sel(r.namaPos(t.posId)),
      sel(t.ket),
      t.nominal,
    ].join(';'));
  }
  final dir = await getTemporaryDirectory();
  final f = File('${dir.path}/kas_${_namaFile(judul)}.csv');
  await f.writeAsString('﻿$b'); // BOM agar Excel membaca huruf dengan benar
  await Share.shareXFiles([XFile(f.path, mimeType: 'text/csv')], text: 'Data kas ${r.namaMasjid} - $judul');
}

Future<void> bagikanPdfZakat(int tahun) async {
  final r = Repo.i;
  final m = r.muzakki.where((e) => e.tahun == tahun).toList().reversed.toList();
  final s = r.penyaluran.where((e) => e.tahun == tahun).toList().reversed.toList();
  final uangMasuk = m.fold(0, (a, e) => a + e.uang);
  final kgMasuk = m.fold(0.0, (a, e) => a + e.kg);
  final uangKeluar = s.fold(0, (a, e) => a + e.uang);
  final kgKeluar = s.fold(0.0, (a, e) => a + e.kg);
  final doc = pw.Document();
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(32),
    build: (c) => [
      _kop('Laporan zakat fitrah $tahun'),
      _tabel(['Uraian', 'Uang', 'Beras'], [
        ['Diterima (${m.length} muzakki, ${m.fold(0, (a, e) => a + e.jiwa)} jiwa)', rp(uangMasuk), kg(kgMasuk)],
        ['Disalurkan (${s.length} mustahik)', rp(uangKeluar), kg(kgKeluar)],
        ['Sisa', rp(uangMasuk - uangKeluar), kg(kgMasuk - kgKeluar)],
      ], kanan: {1, 2}),
      pw.SizedBox(height: 12),
      pw.Text('Penerimaan', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 4),
      _tabel(['Tanggal', 'Nama', 'Jiwa', 'Uang', 'Beras'], [
        for (final e in m) [tgl(e.tanggal), _aman(e.nama), '${e.jiwa}', e.beras ? '' : angka(e.uang), e.beras ? kg(e.kg) : ''],
      ], kanan: {2, 3, 4}),
      pw.SizedBox(height: 12),
      pw.Text('Penyaluran', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 4),
      _tabel(['Tanggal', 'Nama', 'Golongan', 'Uang', 'Beras'], [
        for (final e in s) [tgl(e.tanggal), _aman(e.nama), e.golongan, angka(e.uang), kg(e.kg)],
      ], kanan: {3, 4}),
      _ttd(),
    ],
  ));
  await _bagikan(doc, 'zakat_fitrah_$tahun');
}

Future<void> bagikanPdfQurban(int tahun) async {
  final r = Repo.i;
  final d = r.qurban.where((e) => e.tahun == tahun).toList();
  final doc = pw.Document();
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(32),
    build: (c) => [
      _kop('Daftar peserta qurban $tahun'),
      _tabel(['Kelompok', 'Nama', 'Hewan', 'Harga', 'Disetor', 'Status'], [
        for (final e in d)
          [
            _aman(e.kelompok),
            _aman(e.nama),
            e.hewan,
            angka(e.harga),
            angka(e.dibayar),
            e.lunas ? 'Lunas' : 'Kurang ${angka(e.harga - e.dibayar)}',
          ],
      ], kanan: {3, 4}),
      pw.SizedBox(height: 8),
      pw.Text('Total disetor ${rp(d.fold(0, (a, e) => a + e.dibayar))} dari ${rp(d.fold(0, (a, e) => a + e.harga))}',
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
      _ttd(),
    ],
  ));
  await _bagikan(doc, 'qurban_$tahun');
}
