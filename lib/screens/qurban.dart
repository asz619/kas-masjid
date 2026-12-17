import 'package:flutter/material.dart';

import '../ekspor.dart';
import '../repo.dart';
import '../util.dart';

class QurbanPage extends StatefulWidget {
  const QurbanPage({super.key});

  @override
  State<QurbanPage> createState() => _QurbanPageState();
}

class _QurbanPageState extends State<QurbanPage> {
  int _tahun = DateTime.now().year;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Repo.i,
      builder: (context, _) {
        final d = Repo.i.qurban.where((e) => e.tahun == _tahun).toList();
        final kelompok = <String, List<Qurban>>{};
        for (final e in d) {
          kelompok.putIfAbsent(e.kelompok.isEmpty ? e.hewan : e.kelompok, () => []).add(e);
        }
        final terkumpul = d.fold(0, (a, e) => a + e.dibayar);
        final target = d.fold(0, (a, e) => a + e.harga);
        final sapi = d.where((e) => e.hewan == 'Sapi').map((e) => e.kelompok).toSet().length;
        final kambing = d.where((e) => e.hewan == 'Kambing').length;
        return Scaffold(
          appBar: AppBar(
            title: Text('Qurban $_tahun'),
            actions: [
              IconButton(tooltip: 'Laporan PDF', onPressed: () => bagikanPdfQurban(_tahun), icon: const Icon(Icons.picture_as_pdf)),
              PopupMenuButton<int>(
                onSelected: (v) => setState(() => _tahun += v),
                itemBuilder: (_) => [
                  PopupMenuItem(value: -1, child: Text('Tahun ${_tahun - 1}')),
                  PopupMenuItem(value: 1, child: Text('Tahun ${_tahun + 1}')),
                ],
              ),
            ],
          ),
          body: ListView(padding: const EdgeInsets.only(bottom: 90), children: [
            Container(
              color: hijau.withValues(alpha: 0.08),
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${d.length} peserta · $sapi kelompok sapi · $kambing kambing'),
                const SizedBox(height: 6),
                Text('Terkumpul ${rp(terkumpul)} dari ${rp(target)}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 6),
                LinearProgressIndicator(value: target == 0 ? 0 : terkumpul / target, minHeight: 8),
              ]),
            ),
            if (d.isEmpty) const Kosong(Icons.pets, 'Belum ada peserta qurban.\nSapi bisa dibagi 7 orang dalam satu kelompok.'),
            for (final k in kelompok.entries) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                child: Text(
                  '${k.key}${k.value.first.hewan == 'Sapi' ? ' (${k.value.length}/7 orang)' : ''}',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              for (final e in k.value)
                ListTile(
                  title: Text(e.nama),
                  subtitle: Text('${e.hewan} · disetor ${rp(e.dibayar)} dari ${rp(e.harga)}'),
                  trailing: e.lunas
                      ? const Chip(label: Text('Lunas'), backgroundColor: Color(0xFFD1FAE5))
                      : Text('Kurang\n${rp(e.harga - e.dibayar)}',
                          textAlign: TextAlign.end, style: const TextStyle(color: merah, fontSize: 12)),
                  onTap: () => _form(e),
                ),
            ],
          ]),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _form(null),
            icon: const Icon(Icons.add),
            label: const Text('Peserta'),
          ),
        );
      },
    );
  }

  Future<void> _form(Qurban? e) async {
    final nama = TextEditingController(text: e?.nama);
    String hewan = e?.hewan ?? 'Sapi';
    final kel = TextEditingController(text: e?.kelompok ?? _kelompokSaran());
    final harga = TextEditingController(text: e == null ? '' : angka(e.harga));
    final dibayar = TextEditingController(text: e == null || e.dibayar == 0 ? '' : angka(e.dibayar));
    final hasil = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(c).viewInsets.bottom + 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(e == null ? 'Tambah peserta' : 'Ubah peserta', style: Theme.of(c).textTheme.titleLarge),
            const SizedBox(height: 12),
            TextField(
              controller: nama,
              autofocus: e == null,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nama peserta (shohibul qurban)'),
            ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Sapi', label: Text('Sapi (1/7)')),
                ButtonSegment(value: 'Kambing', label: Text('Kambing')),
              ],
              selected: {hewan},
              onSelectionChanged: (v) => set(() {
                hewan = v.first;
                if (e == null) kel.text = hewan == 'Sapi' ? _kelompokSaran() : 'Kambing';
              }),
            ),
            const SizedBox(height: 12),
            TextField(controller: kel, decoration: const InputDecoration(labelText: 'Kelompok', hintText: 'Sapi 1')),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: harga,
                  keyboardType: TextInputType.number,
                  inputFormatters: [RupiahFormatter()],
                  decoration: const InputDecoration(labelText: 'Harga / bagian', prefixText: 'Rp '),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: dibayar,
                  keyboardType: TextInputType.number,
                  inputFormatters: [RupiahFormatter()],
                  decoration: const InputDecoration(labelText: 'Sudah disetor', prefixText: 'Rp '),
                ),
              ),
            ]),
            const SizedBox(height: 16),
            Row(children: [
              if (e != null)
                TextButton(onPressed: () => Navigator.pop(c, 'hapus'), child: const Text('Hapus', style: TextStyle(color: merah))),
              const Spacer(),
              FilledButton(onPressed: () => Navigator.pop(c, 'simpan'), child: const Text('Simpan')),
            ]),
          ]),
        ),
      ),
    );
    if (hasil == 'hapus' && e != null) {
      await Repo.i.hapus('qurban', e.id);
    } else if (hasil == 'simpan') {
      if (nama.text.trim().isEmpty) {
        if (mounted) pesan(context, 'Nama wajib diisi.');
        return;
      }
      await Repo.i.simpanQurban(
        id: e?.id,
        tahun: _tahun,
        nama: nama.text,
        hewan: hewan,
        kelompok: kel.text.trim().isEmpty ? hewan : kel.text,
        harga: angkaDari(harga.text),
        dibayar: angkaDari(dibayar.text),
      );
    }
  }

  /// Kelompok sapi pertama yang belum berisi 7 orang.
  String _kelompokSaran() {
    final d = Repo.i.qurban.where((e) => e.tahun == _tahun && e.hewan == 'Sapi');
    for (var n = 1;; n++) {
      final k = 'Sapi $n';
      if (d.where((e) => e.kelompok == k).length < 7) return k;
    }
  }
}
