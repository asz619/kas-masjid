import 'package:flutter/material.dart';

import '../repo.dart';
import '../util.dart';
import 'catat.dart';
import 'pro_page.dart';
import 'transaksi.dart';
import 'tv.dart';

class BerandaPage extends StatelessWidget {
  const BerandaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Repo.i,
      builder: (context, _) {
        final r = Repo.i;
        final terbaru = r.trx.take(5).toList();
        return Scaffold(
          appBar: AppBar(
            title: Text(r.namaMasjid, overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(
                tooltip: 'Mode TV',
                icon: const Icon(Icons.tv),
                onPressed: () async {
                  if (await butuhPro(context, 'Mode TV')) {
                    if (context.mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => const TvPage()));
                  }
                },
              ),
            ],
          ),
          body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 96), children: [
            _KartuSaldo(total: r.saldoTotal),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _Tombol(Icons.add_circle, 'Uang masuk', hijau, () => _catat(context, true))),
              const SizedBox(width: 8),
              Expanded(child: _Tombol(Icons.remove_circle, 'Uang keluar', merah, () => _catat(context, false))),
              const SizedBox(width: 8),
              Expanded(
                child: _Tombol(Icons.inventory_2, 'Kotak Jumat', emas,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => const KotakJumatPage()))),
              ),
            ]),
            const SizedBox(height: 20),
            Text('Saldo per pos dana', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final pos in r.posAktif)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.account_balance_wallet_outlined, color: hijau),
                  title: Text(pos.nama),
                  trailing: Text(rp(r.saldoPos(pos.id)),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
            const SizedBox(height: 12),
            Text('Transaksi terakhir', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            if (terbaru.isEmpty)
              const Kosong(Icons.edit_note, 'Belum ada catatan.\nMulai dengan mencatat saldo awal kas sebagai uang masuk.')
            else
              ...terbaru.map((t) => TrxTile(t)),
          ]),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _catat(context, true),
            icon: const Icon(Icons.add),
            label: const Text('Catat'),
          ),
        );
      },
    );
  }

  void _catat(BuildContext context, bool masuk) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => CatatPage(masuk: masuk)));
}

class _KartuSaldo extends StatelessWidget {
  final int total;
  const _KartuSaldo({required this.total});

  @override
  Widget build(BuildContext context) {
    final bulanIni = DateTime(DateTime.now().year, DateTime.now().month);
    final bulanDepan = DateTime(bulanIni.year, bulanIni.month + 1);
    final rk = Repo.i.ringkasan(bulanIni, bulanDepan).values;
    final masuk = rk.fold(0, (a, r) => a + r.masuk);
    final keluar = rk.fold(0, (a, r) => a + r.keluar);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [hijau, hijauTua]),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Saldo kas', style: TextStyle(color: Colors.white70)),
        const SizedBox(height: 4),
        FittedBox(
          child: Text(rp(total),
              style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 12),
        Text(bulanTahun(bulanIni), style: const TextStyle(color: Colors.white70, fontSize: 12)),
        const SizedBox(height: 4),
        Row(children: [
          const Icon(Icons.arrow_downward, color: Colors.white, size: 16),
          Text(' Masuk ${rp(masuk)}', style: const TextStyle(color: Colors.white)),
          const SizedBox(width: 16),
          const Icon(Icons.arrow_upward, color: Colors.white, size: 16),
          Text(' Keluar ${rp(keluar)}', style: const TextStyle(color: Colors.white)),
        ]),
      ]),
    );
  }
}

class _Tombol extends StatelessWidget {
  final IconData ikon;
  final String label;
  final Color warna;
  final VoidCallback aksi;
  const _Tombol(this.ikon, this.label, this.warna, this.aksi);

  @override
  Widget build(BuildContext context) => Material(
        color: warna.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: aksi,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(children: [
              Icon(ikon, color: warna, size: 30),
              const SizedBox(height: 4),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      );
}
