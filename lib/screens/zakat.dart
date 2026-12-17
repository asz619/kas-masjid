import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../ekspor.dart';
import '../repo.dart';
import '../util.dart';

class ZakatPage extends StatefulWidget {
  const ZakatPage({super.key});

  @override
  State<ZakatPage> createState() => _ZakatPageState();
}

class _ZakatPageState extends State<ZakatPage> {
  int _tahun = DateTime.now().year;

  String _ringkasanTeks() {
    final r = Repo.i;
    final m = r.muzakki.where((e) => e.tahun == _tahun);
    final s = r.penyaluran.where((e) => e.tahun == _tahun);
    final uang = m.fold(0, (a, e) => a + e.uang), kgM = m.fold(0.0, (a, e) => a + e.kg);
    final uangS = s.fold(0, (a, e) => a + e.uang), kgS = s.fold(0.0, (a, e) => a + e.kg);
    return 'Laporan Zakat Fitrah $_tahun\n${r.namaMasjid}\n\n'
        'Muzakki: ${m.length} KK, ${m.fold(0, (a, e) => a + e.jiwa)} jiwa\n'
        'Diterima: ${rp(uang)} dan beras ${kg(kgM)}\n'
        'Disalurkan ke ${s.length} mustahik: ${rp(uangS)} dan beras ${kg(kgS)}\n'
        'Sisa: ${rp(uang - uangS)} dan beras ${kg(kgM - kgS)}';
  }

  Future<void> _aturBesaran() async {
    final uang = TextEditingController(text: angka(Repo.i.fitrahUang));
    final berat = TextEditingController(text: Repo.i.fitrahKg.toString().replaceAll('.', ','));
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Besaran zakat per jiwa'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: uang,
            keyboardType: TextInputType.number,
            inputFormatters: [RupiahFormatter()],
            decoration: const InputDecoration(labelText: 'Uang per jiwa', prefixText: 'Rp '),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: berat,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Beras per jiwa', suffixText: 'kg'),
          ),
          const SizedBox(height: 8),
          const Text('Sesuaikan dengan ketetapan BAZNAS atau Kemenag daerah setempat.', style: TextStyle(fontSize: 12)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok == true) {
      await Repo.i.simpanFitrah(
          angkaDari(uang.text), double.tryParse(berat.text.replaceAll(',', '.')) ?? Repo.i.fitrahKg);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: ListenableBuilder(
        listenable: Repo.i,
        builder: (context, _) {
          final r = Repo.i;
          final m = r.muzakki.where((e) => e.tahun == _tahun).toList();
          final s = r.penyaluran.where((e) => e.tahun == _tahun).toList();
          final uang = m.fold(0, (a, e) => a + e.uang), kgM = m.fold(0.0, (a, e) => a + e.kg);
          final uangS = s.fold(0, (a, e) => a + e.uang), kgS = s.fold(0.0, (a, e) => a + e.kg);
          return Scaffold(
            appBar: AppBar(
              title: Text('Zakat fitrah $_tahun'),
              actions: [
                IconButton(tooltip: 'Besaran per jiwa', onPressed: _aturBesaran, icon: const Icon(Icons.tune)),
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'teks') await Share.share(_ringkasanTeks());
                    if (v == 'pdf') await bagikanPdfZakat(_tahun);
                    if (v == 'lalu') setState(() => _tahun--);
                    if (v == 'depan') setState(() => _tahun++);
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'teks', child: Text('Kirim ringkasan ke WhatsApp')),
                    const PopupMenuItem(value: 'pdf', child: Text('Laporan PDF')),
                    PopupMenuItem(value: 'lalu', child: Text('Tahun ${_tahun - 1}')),
                    PopupMenuItem(value: 'depan', child: Text('Tahun ${_tahun + 1}')),
                  ],
                ),
              ],
              bottom: const TabBar(
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                indicatorColor: emas,
                tabs: [Tab(text: 'Penerimaan'), Tab(text: 'Penyaluran')],
              ),
            ),
            body: Column(children: [
              Container(
                color: hijau.withValues(alpha: 0.08),
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  _Angka('Diterima', rp(uang), kg(kgM)),
                  _Angka('Disalurkan', rp(uangS), kg(kgS)),
                  _Angka('Sisa', rp(uang - uangS), kg(kgM - kgS)),
                ]),
              ),
              Expanded(
                child: TabBarView(children: [
                  m.isEmpty
                      ? const Kosong(Icons.volunteer_activism, 'Belum ada muzakki tercatat.')
                      : ListView(children: [
                          for (final e in m)
                            ListTile(
                              title: Text(e.nama),
                              subtitle: Text('${e.jiwa} jiwa · ${tgl(e.tanggal)}'),
                              trailing: Text(e.beras ? kg(e.kg) : rp(e.uang),
                                  style: const TextStyle(fontWeight: FontWeight.bold)),
                              onTap: () => _formMuzakki(e),
                            ),
                        ]),
                  s.isEmpty
                      ? const Kosong(Icons.handshake, 'Belum ada penyaluran tercatat.')
                      : ListView(children: [
                          for (final e in s)
                            ListTile(
                              title: Text(e.nama),
                              subtitle: Text('${e.golongan} · ${tgl(e.tanggal)}'),
                              trailing: Text(
                                [if (e.uang > 0) rp(e.uang), if (e.kg > 0) kg(e.kg)].join(' + '),
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              onTap: () => _formPenyaluran(e),
                            ),
                        ]),
                ]),
              ),
            ]),
            floatingActionButton: Builder(
              builder: (c) => FloatingActionButton.extended(
                onPressed: () => DefaultTabController.of(c).index == 0 ? _formMuzakki(null) : _formPenyaluran(null),
                icon: const Icon(Icons.add),
                label: const Text('Tambah'),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _formMuzakki(Muzakki? e) async {
    final nama = TextEditingController(text: e?.nama);
    int jiwa = e?.jiwa ?? 1;
    bool beras = e?.beras ?? false;
    final nominal = TextEditingController();
    void hitung() {
      nominal.text = beras
          ? (jiwa * Repo.i.fitrahKg).toString().replaceAll('.', ',')
          : angka(jiwa * Repo.i.fitrahUang);
    }

    if (e == null) {
      hitung();
    } else {
      nominal.text = e.beras ? e.kg.toString().replaceAll('.', ',') : angka(e.uang);
    }
    final hasil = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(c).viewInsets.bottom + 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(e == null ? 'Tambah muzakki' : 'Ubah muzakki', style: Theme.of(c).textTheme.titleLarge),
            const SizedBox(height: 12),
            TextField(
              controller: nama,
              autofocus: e == null,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nama kepala keluarga'),
            ),
            const SizedBox(height: 12),
            Row(children: [
              const Text('Jumlah jiwa'),
              const Spacer(),
              IconButton(
                  onPressed: jiwa > 1 ? () => set(() { jiwa--; hitung(); }) : null,
                  icon: const Icon(Icons.remove_circle_outline)),
              Text('$jiwa', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              IconButton(onPressed: () => set(() { jiwa++; hitung(); }), icon: const Icon(Icons.add_circle_outline)),
            ]),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Uang')),
                ButtonSegment(value: true, label: Text('Beras')),
              ],
              selected: {beras},
              onSelectionChanged: (v) => set(() { beras = v.first; hitung(); }),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nominal,
              keyboardType: beras ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.number,
              inputFormatters: beras ? null : [RupiahFormatter()],
              decoration: InputDecoration(
                labelText: beras ? 'Beras' : 'Uang',
                prefixText: beras ? null : 'Rp ',
                suffixText: beras ? 'kg' : null,
              ),
            ),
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
      await Repo.i.hapus('muzakki', e.id);
    } else if (hasil == 'simpan') {
      if (nama.text.trim().isEmpty) {
        if (mounted) pesan(context, 'Nama wajib diisi.');
        return;
      }
      await Repo.i.simpanMuzakki(
        id: e?.id,
        tahun: _tahun,
        nama: nama.text,
        jiwa: jiwa,
        beras: beras,
        uang: beras ? 0 : angkaDari(nominal.text),
        kg: beras ? (double.tryParse(nominal.text.replaceAll(',', '.')) ?? 0) : 0,
        tanggal: e?.tanggal ?? hariIni(),
      );
    }
  }

  Future<void> _formPenyaluran(Penyaluran? e) async {
    final nama = TextEditingController(text: e?.nama);
    String golongan = e?.golongan ?? 'Fakir';
    final uang = TextEditingController(text: e == null || e.uang == 0 ? '' : angka(e.uang));
    final berat = TextEditingController(text: e == null || e.kg == 0 ? '' : e.kg.toString().replaceAll('.', ','));
    final hasil = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(c).viewInsets.bottom + 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(e == null ? 'Tambah penyaluran' : 'Ubah penyaluran', style: Theme.of(c).textTheme.titleLarge),
            const SizedBox(height: 12),
            TextField(
              controller: nama,
              autofocus: e == null,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nama penerima (mustahik)'),
            ),
            const SizedBox(height: 12),
            Wrap(spacing: 6, runSpacing: -4, children: [
              for (final g in asnaf)
                ChoiceChip(label: Text(g), selected: golongan == g, onSelected: (_) => set(() => golongan = g)),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: uang,
                  keyboardType: TextInputType.number,
                  inputFormatters: [RupiahFormatter()],
                  decoration: const InputDecoration(labelText: 'Uang', prefixText: 'Rp '),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: berat,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Beras', suffixText: 'kg'),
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
      await Repo.i.hapus('penyaluran', e.id);
    } else if (hasil == 'simpan') {
      if (nama.text.trim().isEmpty) {
        if (mounted) pesan(context, 'Nama wajib diisi.');
        return;
      }
      await Repo.i.simpanPenyaluran(
        id: e?.id,
        tahun: _tahun,
        nama: nama.text,
        golongan: golongan,
        uang: angkaDari(uang.text),
        kg: double.tryParse(berat.text.replaceAll(',', '.')) ?? 0,
        tanggal: e?.tanggal ?? hariIni(),
      );
    }
  }
}

class _Angka extends StatelessWidget {
  final String label, uang, beras;
  const _Angka(this.label, this.uang, this.beras);

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          Text(label, style: const TextStyle(fontSize: 12)),
          FittedBox(child: Text(uang, style: const TextStyle(fontWeight: FontWeight.bold))),
          Text(beras, style: const TextStyle(fontSize: 12)),
        ]),
      );
}
