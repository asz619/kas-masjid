import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../ekspor.dart';
import '../pro.dart';
import '../repo.dart';
import '../util.dart';
import 'pro_page.dart';

class LaporanPage extends StatefulWidget {
  const LaporanPage({super.key});

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  bool _tahunan = false;
  DateTime _acuan = DateTime(DateTime.now().year, DateTime.now().month);
  final _kunci = GlobalKey();
  bool _sibuk = false;

  DateTime get _mulai => _tahunan ? DateTime(_acuan.year) : _acuan;
  DateTime get _akhir => _tahunan ? DateTime(_acuan.year + 1) : DateTime(_acuan.year, _acuan.month + 1);
  String get _judul => _tahunan ? 'Tahun ${_acuan.year}' : bulanTahun(_acuan);

  void _geser(int arah) => setState(() {
        _acuan = _tahunan ? DateTime(_acuan.year + arah, _acuan.month) : DateTime(_acuan.year, _acuan.month + arah);
      });

  Future<void> _jalankan(Future<void> Function() kerja) async {
    if (_sibuk) return;
    setState(() => _sibuk = true);
    try {
      await kerja();
    } catch (e) {
      if (mounted) pesan(context, 'Gagal: $e');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _bagikanGambar() => _jalankan(() async {
        final b = _kunci.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final img = await b.toImage(pixelRatio: 3);
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        final dir = await getTemporaryDirectory();
        final f = File('${dir.path}/laporan_kas_${_mulai.year}_${_mulai.month}.png');
        await f.writeAsBytes(data!.buffer.asUint8List());
        await Share.shareXFiles([XFile(f.path)], text: 'Laporan kas ${Repo.i.namaMasjid} - $_judul');
      });

  Future<void> _pdf() async {
    if (!await butuhPro(context, 'Laporan PDF')) return;
    await _jalankan(() => bagikanPdfKas(_judul, _mulai, _akhir));
  }

  Future<void> _csv() async {
    if (!await butuhPro(context, 'Ekspor CSV')) return;
    await _jalankan(() => bagikanCsvKas(_judul, _mulai, _akhir));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([Repo.i, Pro.i]),
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Laporan')),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Bulanan')),
                ButtonSegment(value: true, label: Text('Tahunan'), icon: Icon(Icons.workspace_premium, size: 16)),
              ],
              selected: {_tahunan},
              onSelectionChanged: (s) async {
                if (s.first && !await butuhPro(context, 'Laporan tahunan')) return;
                setState(() => _tahunan = s.first);
              },
            ),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(onPressed: () => _geser(-1), icon: const Icon(Icons.chevron_left)),
            SizedBox(
                width: 160,
                child: Text(_judul, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium)),
            IconButton(onPressed: () => _geser(1), icon: const Icon(Icons.chevron_right)),
          ]),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: RepaintBoundary(
                key: _kunci,
                child: KartuLaporan(judul: _judul, mulai: _mulai, akhir: _akhir, pro: Pro.i.aktif),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: _sibuk ? null : _bagikanGambar,
                    icon: const Icon(Icons.share),
                    label: const Text('Kirim ke WhatsApp'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(onPressed: _sibuk ? null : _pdf, child: const Text('PDF')),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(onPressed: _sibuk ? null : _csv, child: const Text('CSV')),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Laporan berbentuk kartu putih: juga dipakai sebagai gambar yang dibagikan.
class KartuLaporan extends StatelessWidget {
  final String judul;
  final DateTime mulai, akhir;
  final bool pro;
  const KartuLaporan({super.key, required this.judul, required this.mulai, required this.akhir, required this.pro});

  @override
  Widget build(BuildContext context) {
    final r = Repo.i;
    final rk = r.ringkasan(mulai, akhir);
    final posTampil = r.pos.where((x) {
      final s = rk[x.id];
      return !x.arsip || (s != null && (s.akhir != 0 || s.masuk != 0 || s.keluar != 0));
    }).toList();
    final total = Ringkasan();
    for (final s in rk.values) {
      total
        ..awal += s.awal
        ..masuk += s.masuk
        ..keluar += s.keluar;
    }
    final daftar = r.trxPeriode(mulai, akhir);
    const kecil = TextStyle(fontSize: 11, color: Colors.black87);
    const tebal = TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black);
    final logo = r.logo;

    Widget baris(String a, String b, {TextStyle gaya = kecil, Color? warna}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [
            Expanded(child: Text(a, style: gaya)),
            Text(b, style: gaya.copyWith(color: warna)),
          ]),
        );

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          if (pro && logo != null && File(logo).existsSync())
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: ClipRRect(
                  borderRadius: BorderRadius.circular(6), child: Image.file(File(logo), width: 44, height: 44)),
            )
          else
            const Padding(padding: EdgeInsets.only(right: 10), child: Icon(Icons.mosque, color: hijau, size: 40)),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.namaMasjid, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: hijauTua)),
              if (r.alamat.isNotEmpty) Text(r.alamat, style: kecil),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          color: hijau,
          child: Text('LAPORAN KAS - ${judul.toUpperCase()}',
              textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 10),
        baris('Saldo awal', rp(total.awal), gaya: tebal),
        baris('Total pemasukan', rp(total.masuk), gaya: tebal, warna: hijau),
        baris('Total pengeluaran', rp(total.keluar), gaya: tebal, warna: merah),
        const Divider(),
        baris('SALDO AKHIR', rp(total.akhir), gaya: tebal.copyWith(fontSize: 15)),
        const SizedBox(height: 10),
        const Text('Rincian per pos dana', style: tebal),
        const SizedBox(height: 4),
        Table(
          columnWidths: const {0: FlexColumnWidth(1.4)},
          border: TableBorder.all(color: Colors.grey.shade300, width: 0.5),
          children: [
            TableRow(
              decoration: BoxDecoration(color: Colors.grey.shade100),
              children: [for (final h in ['Pos', 'Awal', 'Masuk', 'Keluar', 'Akhir']) _sel(h, tebal)],
            ),
            for (final x in posTampil)
              TableRow(children: [
                _sel(x.nama, kecil),
                _sel(angka(rk[x.id]?.awal ?? 0), kecil, kanan: true),
                _sel(angka(rk[x.id]?.masuk ?? 0), kecil, kanan: true),
                _sel(angka(rk[x.id]?.keluar ?? 0), kecil, kanan: true),
                _sel(angka(rk[x.id]?.akhir ?? 0), kecil.copyWith(fontWeight: FontWeight.bold), kanan: true),
              ]),
          ],
        ),
        const SizedBox(height: 12),
        Text('Rincian transaksi (${daftar.length})', style: tebal),
        const SizedBox(height: 4),
        if (daftar.isEmpty) const Text('Tidak ada transaksi.', style: kecil),
        for (final t in daftar)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 48, child: Text(tglPendek(t.tanggal), style: kecil)),
              Expanded(child: Text('${t.ket} (${r.namaPos(t.posId)})', style: kecil)),
              Text('${t.masuk ? '+' : '-'}${angka(t.nominal)}', style: kecil.copyWith(color: t.masuk ? hijau : merah)),
            ]),
          ),
        const SizedBox(height: 12),
        Text(
          pro
              ? 'Dicetak ${tgl(DateTime.now())}'
              : 'Dicetak ${tgl(DateTime.now())} · dibuat dengan aplikasi Kas Masjid',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 9, color: Colors.grey.shade600),
        ),
      ]),
    );
  }

  static Widget _sel(String s, TextStyle g, {bool kanan = false}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        child: Text(s, style: g, textAlign: kanan ? TextAlign.right : TextAlign.left),
      );
}
