import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../repo.dart';
import '../util.dart';

enum Jenis { masuk, keluar, pindah }

const _saranMasuk = ['Saldo awal', 'Infaq harian', 'Donatur tetap', 'Sedekah', 'Infaq pengajian'];
const _saranKeluar = ['Listrik', 'Air', 'Kebersihan', 'Honor marbot', 'Honor khatib', 'Perbaikan', 'Konsumsi'];

class CatatPage extends StatefulWidget {
  final Trx? trx;
  final bool masuk;
  const CatatPage({super.key, this.trx, this.masuk = true});

  @override
  State<CatatPage> createState() => _CatatPageState();
}

class _CatatPageState extends State<CatatPage> {
  late Jenis _jenis;
  final _nominal = TextEditingController();
  final _ket = TextEditingController();
  late DateTime _tanggal;
  int? _pos;
  int? _posTujuan;
  String? _foto;

  @override
  void initState() {
    super.initState();
    final t = widget.trx;
    final aktif = Repo.i.posAktif;
    if (t != null) {
      _jenis = t.masuk ? Jenis.masuk : Jenis.keluar;
      _nominal.text = angka(t.nominal);
      _ket.text = t.ket;
      _tanggal = t.tanggal;
      _pos = t.posId;
      _foto = t.foto;
    } else {
      _jenis = widget.masuk ? Jenis.masuk : Jenis.keluar;
      _tanggal = hariIni();
      _pos = aktif.isEmpty ? null : aktif.first.id;
      _posTujuan = aktif.length > 1 ? aktif[1].id : null;
    }
  }

  Future<void> _ambilFoto(ImageSource sumber) async {
    final f = await ImagePicker().pickImage(source: sumber, maxWidth: 1600, imageQuality: 75);
    if (f == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory(p.join(dir.path, 'nota'));
    await folder.create(recursive: true);
    final tujuan = p.join(folder.path, 'nota_${DateTime.now().millisecondsSinceEpoch}.jpg');
    await File(f.path).copy(tujuan);
    setState(() => _foto = tujuan);
  }

  Future<void> _simpan() async {
    final n = angkaDari(_nominal.text);
    if (n <= 0) return pesan(context, 'Isi nominal dulu.');
    if (_pos == null) return pesan(context, 'Pilih pos dana.');
    if (_jenis == Jenis.pindah) {
      if (_posTujuan == null || _posTujuan == _pos) return pesan(context, 'Pilih pos tujuan yang berbeda.');
      await Repo.i.pindahDana(_tanggal, n, _pos!, _posTujuan!, _ket.text);
    } else {
      await Repo.i.simpanTrx(
        id: widget.trx?.id,
        tanggal: _tanggal,
        masuk: _jenis == Jenis.masuk,
        nominal: n,
        posId: _pos!,
        ket: _ket.text.trim().isEmpty ? (_jenis == Jenis.masuk ? 'Pemasukan' : 'Pengeluaran') : _ket.text,
        foto: _foto,
      );
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _hapus() async {
    if (!await yakin(context, 'Hapus transaksi?', 'Catatan ini akan dihapus dari buku kas.')) return;
    await Repo.i.hapusTrx(widget.trx!.id);
    if (mounted) Navigator.pop(context);
  }

  void _tambah(int n) {
    final total = angkaDari(_nominal.text) + n;
    setState(() => _nominal.text = angka(total));
  }

  Widget _pilihPos(String label, int? nilai, ValueChanged<int> ubah) {
    final daftar = Repo.i.posAktif.toList();
    final lama = nilai == null ? null : Repo.i.posById(nilai);
    if (lama != null && lama.arsip) daftar.add(lama);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 6),
      Wrap(spacing: 8, runSpacing: 4, children: [
        for (final x in daftar)
          ChoiceChip(label: Text(x.nama), selected: nilai == x.id, onSelected: (_) => setState(() => ubah(x.id))),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final edit = widget.trx != null;
    final warna = switch (_jenis) { Jenis.masuk => hijau, Jenis.keluar => merah, Jenis.pindah => emas };
    final saran = _jenis == Jenis.keluar
        ? {...Repo.i.ketSering(false), ..._saranKeluar}.take(8)
        : {...Repo.i.ketSering(true), ..._saranMasuk}.take(8);
    return Scaffold(
      appBar: AppBar(
        title: Text(edit ? 'Ubah transaksi' : 'Catat transaksi'),
        actions: [if (edit) IconButton(tooltip: 'Hapus', onPressed: _hapus, icon: const Icon(Icons.delete_outline))],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        SegmentedButton<Jenis>(
          segments: [
            const ButtonSegment(value: Jenis.masuk, label: Text('Masuk'), icon: Icon(Icons.south_west)),
            const ButtonSegment(value: Jenis.keluar, label: Text('Keluar'), icon: Icon(Icons.north_east)),
            if (!edit) const ButtonSegment(value: Jenis.pindah, label: Text('Pindah'), icon: Icon(Icons.swap_horiz)),
          ],
          selected: {_jenis},
          onSelectionChanged: (s) => setState(() => _jenis = s.first),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _nominal,
          autofocus: !edit,
          keyboardType: TextInputType.number,
          inputFormatters: [RupiahFormatter()],
          style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: warna),
          decoration: const InputDecoration(prefixText: 'Rp ', labelText: 'Nominal'),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          for (final n in [5000, 10000, 50000, 100000])
            ActionChip(label: Text('+${angka(n)}'), onPressed: () => _tambah(n)),
          ActionChip(label: const Text('Hapus'), onPressed: () => setState(_nominal.clear)),
        ]),
        const SizedBox(height: 16),
        _pilihPos(_jenis == Jenis.pindah ? 'Dari pos' : 'Pos dana', _pos, (v) => _pos = v),
        if (_jenis == Jenis.pindah) ...[
          const SizedBox(height: 12),
          _pilihPos('Ke pos', _posTujuan, (v) => _posTujuan = v),
        ],
        const SizedBox(height: 16),
        TextField(
          controller: _ket,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Keterangan'),
        ),
        if (_jenis != Jenis.pindah) ...[
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: -4, children: [
            for (final s in saran)
              ActionChip(
                label: Text(s),
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() => _ket.text = s),
              ),
          ]),
        ],
        const SizedBox(height: 12),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.event),
          title: Text(tglPanjang(_tanggal)),
          trailing: const Text('Ubah'),
          onTap: () async {
            final d = await showDatePicker(
              context: context,
              initialDate: _tanggal,
              firstDate: DateTime(2000),
              lastDate: DateTime.now().add(const Duration(days: 366)),
            );
            if (d != null) setState(() => _tanggal = d);
          },
        ),
        if (_jenis == Jenis.keluar) ...[
          const Divider(),
          Row(children: [
            const Icon(Icons.receipt),
            const SizedBox(width: 12),
            const Expanded(child: Text('Foto nota')),
            IconButton(tooltip: 'Kamera', onPressed: () => _ambilFoto(ImageSource.camera), icon: const Icon(Icons.photo_camera)),
            IconButton(tooltip: 'Galeri', onPressed: () => _ambilFoto(ImageSource.gallery), icon: const Icon(Icons.photo)),
          ]),
          if (_foto != null && File(_foto!).existsSync())
            Stack(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(File(_foto!), height: 180, width: double.infinity, fit: BoxFit.cover),
              ),
              Positioned(
                right: 4,
                top: 4,
                child: IconButton.filled(onPressed: () => setState(() => _foto = null), icon: const Icon(Icons.close)),
              ),
            ]),
        ],
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _simpan,
          style: FilledButton.styleFrom(backgroundColor: warna, minimumSize: const Size.fromHeight(54)),
          child: const Text('Simpan', style: TextStyle(fontSize: 18)),
        ),
      ]),
    );
  }
}

/// Rekap kotak amal Jumat: jumlahkan isi beberapa kotak lalu simpan sebagai satu pemasukan.
class KotakJumatPage extends StatefulWidget {
  const KotakJumatPage({super.key});

  @override
  State<KotakJumatPage> createState() => _KotakJumatPageState();
}

class _KotakJumatPageState extends State<KotakJumatPage> {
  final List<TextEditingController> _kotak = [TextEditingController(), TextEditingController()];
  DateTime _tanggal = jumatTerakhir();
  int? _pos = Repo.i.posAktif.isEmpty ? null : Repo.i.posAktif.first.id;

  int get _total => _kotak.fold(0, (a, c) => a + angkaDari(c.text));

  Future<void> _simpan() async {
    if (_total <= 0) return pesan(context, 'Isi jumlah uang di kotak dulu.');
    if (_pos == null) return pesan(context, 'Pilih pos dana.');
    final terisi = _kotak.where((c) => angkaDari(c.text) > 0).length;
    await Repo.i.simpanTrx(
      tanggal: _tanggal,
      masuk: true,
      nominal: _total,
      posId: _pos!,
      ket: 'Infaq kotak Jumat ($terisi kotak)',
    );
    if (!mounted) return;
    pesan(context, 'Kotak Jumat ${rp(_total)} tersimpan.');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rekap kotak Jumat')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.event),
          title: Text(tglPanjang(_tanggal)),
          trailing: const Text('Ubah'),
          onTap: () async {
            final d = await showDatePicker(
                context: context, initialDate: _tanggal, firstDate: DateTime(2000), lastDate: DateTime.now());
            if (d != null) setState(() => _tanggal = d);
          },
        ),
        for (var i = 0; i < _kotak.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TextField(
              controller: _kotak[i],
              keyboardType: TextInputType.number,
              inputFormatters: [RupiahFormatter()],
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontSize: 20),
              decoration: InputDecoration(
                labelText: 'Kotak ${i + 1}',
                prefixText: 'Rp ',
                suffixIcon: _kotak.length > 1
                    ? IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () => setState(() => _kotak.removeAt(i)),
                      )
                    : null,
              ),
            ),
          ),
        OutlinedButton.icon(
          onPressed: () => setState(() => _kotak.add(TextEditingController())),
          icon: const Icon(Icons.add),
          label: const Text('Tambah kotak'),
        ),
        const SizedBox(height: 16),
        Text('Masuk ke pos', style: Theme.of(context).textTheme.labelLarge),
        Wrap(spacing: 8, children: [
          for (final x in Repo.i.posAktif)
            ChoiceChip(label: Text(x.nama), selected: _pos == x.id, onSelected: (_) => setState(() => _pos = x.id)),
        ]),
        const SizedBox(height: 20),
        Card(
          color: emas.withValues(alpha: 0.12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Total', style: TextStyle(fontSize: 18)),
              Text(rp(_total), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _simpan,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
          child: const Text('Simpan ke kas', style: TextStyle(fontSize: 18)),
        ),
      ]),
    );
  }
}
