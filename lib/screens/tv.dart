import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:wakelock_plus/wakelock_plus.dart';

import '../repo.dart';
import '../util.dart';

/// Tampilan layar penuh untuk TV / monitor masjid: jam, saldo per pos, transaksi terbaru, teks berjalan.
class TvPage extends StatefulWidget {
  const TvPage({super.key});

  @override
  State<TvPage> createState() => _TvPageState();
}

class _TvPageState extends State<TvPage> {
  late Timer _detik;
  DateTime _kini = DateTime.now();

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    _detik = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _kini = DateTime.now()));
  }

  @override
  void dispose() {
    _detik.cancel();
    WakelockPlus.disable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = Repo.i;
    final jumat = jumatTerakhir();
    final infaqJumat = r.trx
        .where((t) => t.masuk && !t.tanggal.isBefore(jumat) && t.tanggal.isBefore(jumat.add(const Duration(days: 1))))
        .fold(0, (a, t) => a + t.nominal);
    final terbaru = r.trx.take(7).toList();
    final logo = r.logo;
    return Scaffold(
      backgroundColor: hijauTua,
      body: GestureDetector(
        onDoubleTap: () => Navigator.pop(context),
        child: LayoutBuilder(builder: (context, ukuran) {
          // Rancangan dasar 960x540 (16:9). Skala diambil dari sisi yang paling sempit
          // agar tetap muat di HP tegak maupun TV.
          final s = math.min(ukuran.maxHeight / 540, ukuran.maxWidth / 960);
          TextStyle gaya(double n, {FontWeight? w, Color c = Colors.white}) =>
              TextStyle(fontSize: n * s, fontWeight: w, color: c);
          return Column(children: [
            Container(
              color: hijau,
              padding: EdgeInsets.symmetric(horizontal: 24 * s, vertical: 12 * s),
              child: Row(children: [
                if (logo != null && File(logo).existsSync())
                  Padding(
                    padding: EdgeInsets.only(right: 14 * s),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(File(logo), height: 52 * s, width: 52 * s, fit: BoxFit.cover),
                    ),
                  )
                else
                  Padding(padding: EdgeInsets.only(right: 14 * s), child: Icon(Icons.mosque, color: emas, size: 48 * s)),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(r.namaMasjid, style: gaya(26, w: FontWeight.bold), overflow: TextOverflow.ellipsis),
                    if (r.alamat.isNotEmpty) Text(r.alamat, style: gaya(13, c: Colors.white70), overflow: TextOverflow.ellipsis),
                  ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(DateFormat('HH:mm:ss').format(_kini), style: gaya(32, w: FontWeight.bold, c: emas)),
                  Text(tglPanjang(_kini), style: gaya(13, c: Colors.white70)),
                ]),
              ]),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(18 * s),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    flex: 5,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('SALDO KAS', style: gaya(15, c: Colors.white70)),
                      FittedBox(child: Text(rp(r.saldoTotal), style: gaya(52, w: FontWeight.bold, c: emas))),
                      SizedBox(height: 10 * s),
                      for (final x in r.posAktif)
                        Padding(
                          padding: EdgeInsets.symmetric(vertical: 4 * s),
                          child: Row(children: [
                            Expanded(child: Text(x.nama, style: gaya(18), overflow: TextOverflow.ellipsis)),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(rp(r.saldoPos(x.id)), style: gaya(18, w: FontWeight.bold)),
                              ),
                            ),
                          ]),
                        ),
                      const Spacer(),
                      Container(
                        padding: EdgeInsets.all(12 * s),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(children: [
                          Icon(Icons.inventory_2, color: emas, size: 26 * s),
                          SizedBox(width: 10 * s),
                          Expanded(child: Text('Infaq Jumat, ${tgl(jumat)}', style: gaya(15))),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(rp(infaqJumat), style: gaya(20, w: FontWeight.bold, c: emas)),
                            ),
                          ),
                        ]),
                      ),
                    ]),
                  ),
                  SizedBox(width: 24 * s),
                  Expanded(
                    flex: 6,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('TRANSAKSI TERAKHIR', style: gaya(15, c: Colors.white70)),
                      SizedBox(height: 6 * s),
                      for (final t in terbaru)
                        Container(
                          margin: EdgeInsets.only(bottom: 6 * s),
                          padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 7 * s),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(children: [
                            SizedBox(width: 70 * s, child: Text(tglPendek(t.tanggal), style: gaya(14, c: Colors.white70))),
                            Expanded(child: Text(t.ket, style: gaya(15), overflow: TextOverflow.ellipsis)),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text('${t.masuk ? '+' : '-'}${rp(t.nominal)}',
                                    style: gaya(15,
                                        w: FontWeight.bold,
                                        c: t.masuk ? const Color(0xFF86EFAC) : const Color(0xFFFCA5A5))),
                              ),
                            ),
                          ]),
                        ),
                    ]),
                  ),
                ]),
              ),
            ),
            Container(
              color: Colors.black26,
              height: 40 * s,
              child: TeksBerjalan(r.teksBerjalan, gaya: gaya(17)),
            ),
          ]);
        }),
      ),
    );
  }
}

class TeksBerjalan extends StatefulWidget {
  final String teks;
  final TextStyle gaya;
  const TeksBerjalan(this.teks, {super.key, required this.gaya});

  @override
  State<TeksBerjalan> createState() => _TeksBerjalanState();
}

class _TeksBerjalanState extends State<TeksBerjalan> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 20))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, k) {
      final tp = TextPainter(
        text: TextSpan(text: widget.teks, style: widget.gaya),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      final lebar = tp.width;
      return ClipRect(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) {
            final x = k.maxWidth - (k.maxWidth + lebar) * _c.value;
            return Stack(children: [
              Positioned(
                left: x,
                top: 0,
                bottom: 0,
                child: Center(child: Text(widget.teks, style: widget.gaya, maxLines: 1, softWrap: false)),
              ),
            ]);
          },
        ),
      );
    });
  }
}
