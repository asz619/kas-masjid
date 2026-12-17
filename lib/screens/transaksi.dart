import 'dart:io';

import 'package:flutter/material.dart';

import '../repo.dart';
import '../util.dart';
import 'catat.dart';

class TrxTile extends StatelessWidget {
  final Trx t;
  const TrxTile(this.t, {super.key});

  @override
  Widget build(BuildContext context) {
    final warna = t.masuk ? hijau : merah;
    final adaFoto = t.foto != null && File(t.foto!).existsSync();
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: CircleAvatar(
        backgroundColor: warna.withValues(alpha: 0.12),
        child: Icon(t.masuk ? Icons.south_west : Icons.north_east, color: warna, size: 20),
      ),
      title: Text(t.ket, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Row(children: [
        Flexible(child: Text('${tgl(t.tanggal)} · ${Repo.i.namaPos(t.posId)}', overflow: TextOverflow.ellipsis)),
        if (adaFoto) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.receipt, size: 14)),
      ]),
      trailing: Text('${t.masuk ? '+' : '-'}${rp(t.nominal)}',
          style: TextStyle(color: warna, fontWeight: FontWeight.bold)),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CatatPage(trx: t))),
    );
  }
}

class TransaksiPage extends StatefulWidget {
  const TransaksiPage({super.key});

  @override
  State<TransaksiPage> createState() => _TransaksiPageState();
}

class _TransaksiPageState extends State<TransaksiPage> {
  DateTime _bulan = DateTime(DateTime.now().year, DateTime.now().month);
  int? _pos;
  String _cari = '';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Repo.i,
      builder: (context, _) {
        final akhir = DateTime(_bulan.year, _bulan.month + 1);
        final daftar = Repo.i.trxPeriode(_bulan, akhir).reversed.where((t) {
          if (_pos != null && t.posId != _pos) return false;
          if (_cari.isNotEmpty && !t.ket.toLowerCase().contains(_cari)) return false;
          return true;
        }).toList();
        final masuk = daftar.where((t) => t.masuk).fold(0, (a, t) => a + t.nominal);
        final keluar = daftar.where((t) => !t.masuk).fold(0, (a, t) => a + t.nominal);
        return Scaffold(
          appBar: AppBar(title: const Text('Transaksi')),
          body: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton(
                onPressed: () => setState(() => _bulan = DateTime(_bulan.year, _bulan.month - 1)),
                icon: const Icon(Icons.chevron_left),
              ),
              SizedBox(
                width: 160,
                child: Text(bulanTahun(_bulan),
                    textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
              ),
              IconButton(
                onPressed: () => setState(() => _bulan = DateTime(_bulan.year, _bulan.month + 1)),
                icon: const Icon(Icons.chevron_right),
              ),
            ]),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(children: [
                ChoiceChip(label: const Text('Semua pos'), selected: _pos == null, onSelected: (_) => setState(() => _pos = null)),
                for (final x in Repo.i.pos)
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: ChoiceChip(
                        label: Text(x.nama), selected: _pos == x.id, onSelected: (_) => setState(() => _pos = x.id)),
                  ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: TextField(
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search), hintText: 'Cari keterangan', isDense: true),
                onChanged: (s) => setState(() => _cari = s.trim().toLowerCase()),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Expanded(child: Text('Masuk ${rp(masuk)}', style: const TextStyle(color: hijau))),
                Expanded(
                    child: Text('Keluar ${rp(keluar)}', textAlign: TextAlign.end, style: const TextStyle(color: merah))),
              ]),
            ),
            const Divider(height: 1),
            Expanded(
              child: daftar.isEmpty
                  ? const Kosong(Icons.receipt_long, 'Tidak ada transaksi di bulan ini.')
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      itemCount: daftar.length,
                      itemBuilder: (_, i) => TrxTile(daftar[i]),
                    ),
            ),
          ]),
        );
      },
    );
  }
}
