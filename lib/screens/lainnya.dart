import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../pro.dart';
import '../repo.dart';
import '../util.dart';
import 'pro_page.dart';
import 'profil.dart';
import 'qurban.dart';
import 'tv.dart';
import 'zakat.dart';

class LainnyaPage extends StatelessWidget {
  const LainnyaPage({super.key});

  void _buka(BuildContext context, Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

  Future<void> _bukaPro(BuildContext context, String fitur, Widget w) async {
    if (await butuhPro(context, fitur) && context.mounted) _buka(context, w);
  }

  Future<void> _cadangkan(BuildContext context) async {
    final isi = await Repo.i.eksporJson();
    final dir = await getTemporaryDirectory();
    final t = DateTime.now();
    final f = File('${dir.path}/cadangan_kas_masjid_${t.year}${t.month.toString().padLeft(2, '0')}${t.day.toString().padLeft(2, '0')}.json');
    await f.writeAsString(isi);
    await Share.shareXFiles([XFile(f.path, mimeType: 'application/json')],
        text: 'Cadangan data Kas Masjid. Simpan ke Google Drive atau kirim ke diri sendiri.');
  }

  Future<void> _pulihkan(BuildContext context) async {
    final ok = await yakin(context, 'Pulihkan data?',
        'Semua data di HP ini akan DIGANTI dengan isi file cadangan. Foto nota tidak ikut dipulihkan.',
        ya: 'Pilih file');
    if (!ok) return;
    final hasil = await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
    final file = hasil?.files.single;
    if (file == null) return;
    try {
      final isi = file.bytes != null ? utf8.decode(file.bytes!) : await File(file.path!).readAsString();
      await Repo.i.imporJson(isi);
      if (context.mounted) pesan(context, 'Data berhasil dipulihkan.');
    } catch (e) {
      if (context.mounted) pesan(context, 'File tidak bisa dipulihkan: bukan cadangan Kas Masjid.');
    }
  }

  Future<void> _teksTv(BuildContext context) async {
    final c = TextEditingController(text: Repo.i.teksBerjalan);
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Teks berjalan di mode TV'),
        content: TextField(controller: c, maxLines: 3, decoration: const InputDecoration(hintText: 'Pengumuman')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok == true) await Repo.i.simpanTeksBerjalan(c.text);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Pro.i,
      builder: (context, _) {
        final pro = Pro.i.aktif;
        Widget kunci() => pro ? const Icon(Icons.chevron_right) : const Icon(Icons.workspace_premium, color: emas);
        return Scaffold(
          appBar: AppBar(title: const Text('Lainnya')),
          body: ListView(children: [
            ListTile(
              tileColor: (pro ? hijau : emas).withValues(alpha: 0.12),
              leading: Icon(Icons.workspace_premium, color: pro ? hijau : emas, size: 32),
              title: Text(pro ? 'Kas Masjid Pro aktif' : 'Upgrade ke Kas Masjid Pro',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(pro ? 'Terima kasih atas dukungannya' : 'Mode TV, zakat fitrah, qurban, laporan PDF'),
              onTap: () => _buka(context, const ProPage()),
            ),
            const _Judul('Masjid'),
            ListTile(
              leading: const Icon(Icons.mosque),
              title: const Text('Profil masjid'),
              subtitle: const Text('Nama, alamat, logo'),
              onTap: () => _buka(context, const ProfilPage()),
            ),
            ListTile(
              leading: const Icon(Icons.account_balance_wallet),
              title: const Text('Pos dana'),
              subtitle: const Text('Operasional, pembangunan, anak yatim, dan lainnya'),
              onTap: () => _buka(context, const PosPage()),
            ),
            const _Judul('Fitur musiman'),
            ListTile(
              leading: const Icon(Icons.volunteer_activism),
              title: const Text('Zakat fitrah'),
              trailing: kunci(),
              onTap: () => _bukaPro(context, 'Zakat fitrah', const ZakatPage()),
            ),
            ListTile(
              leading: const Icon(Icons.pets),
              title: const Text('Qurban'),
              trailing: kunci(),
              onTap: () => _bukaPro(context, 'Qurban', const QurbanPage()),
            ),
            const _Judul('Layar masjid'),
            ListTile(
              leading: const Icon(Icons.tv),
              title: const Text('Mode TV'),
              subtitle: const Text('Ketuk dua kali di layar untuk keluar'),
              trailing: kunci(),
              onTap: () => _bukaPro(context, 'Mode TV', const TvPage()),
            ),
            ListTile(
              leading: const Icon(Icons.text_rotation_none),
              title: const Text('Teks berjalan'),
              subtitle: Text(Repo.i.teksBerjalan, maxLines: 1, overflow: TextOverflow.ellipsis),
              onTap: () => _teksTv(context),
            ),
            const _Judul('Data'),
            ListTile(
              leading: const Icon(Icons.cloud_upload),
              title: const Text('Cadangkan data'),
              subtitle: const Text('Simpan file ke Google Drive atau WhatsApp'),
              onTap: () => _cadangkan(context),
            ),
            ListTile(
              leading: const Icon(Icons.restore),
              title: const Text('Pulihkan data'),
              subtitle: const Text('Dari file cadangan, misalnya saat ganti HP'),
              onTap: () => _pulihkan(context),
            ),
            if (kDebugMode)
              SwitchListTile(
                secondary: const Icon(Icons.bug_report),
                title: const Text('Uji Pro (hanya build debug)'),
                value: pro,
                onChanged: Pro.i.ujiDebug,
              ),
            const AboutListTile(
              icon: Icon(Icons.info_outline),
              applicationName: 'Kas Masjid',
              applicationVersion: '1.0.0',
              aboutBoxChildren: [
                Text('Semua data tersimpan di HP ini dan tidak dikirim ke server mana pun. '
                    'Cadangkan data secara berkala agar aman saat HP rusak atau hilang.'),
              ],
            ),
          ]),
        );
      },
    );
  }
}

class _Judul extends StatelessWidget {
  final String teks;
  const _Judul(this.teks);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 4),
        child: Text(teks, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: hijau)),
      );
}

class PosPage extends StatelessWidget {
  const PosPage({super.key});

  Future<String?> _isiNama(BuildContext context, String judul, [String awal = '']) {
    final c = TextEditingController(text: awal);
    return showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(judul),
        content: TextField(
          controller: c,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Misal: Ramadan, Renovasi WC'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('Simpan')),
        ],
      ),
    );
  }

  Future<void> _tambah(BuildContext context) async {
    if (Repo.i.posAktif.length >= batasPosGratis && !await butuhPro(context, 'Lebih dari $batasPosGratis pos dana')) {
      return;
    }
    if (!context.mounted) return;
    final n = await _isiNama(context, 'Pos dana baru');
    if (n != null && n.isNotEmpty) await Repo.i.tambahPos(n);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Repo.i,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Pos dana')),
        body: ListView(children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Pisahkan dana sesuai peruntukannya. Pos yang diarsipkan tidak tampil di pilihan, '
                'tetapi riwayatnya tetap ada di laporan.'),
          ),
          for (final x in Repo.i.pos)
            ListTile(
              leading: Icon(x.arsip ? Icons.archive : Icons.account_balance_wallet, color: x.arsip ? Colors.grey : hijau),
              title: Text(x.nama, style: TextStyle(color: x.arsip ? Colors.grey : null)),
              subtitle: Text('Saldo ${rp(Repo.i.saldoPos(x.id))}${x.arsip ? ' · diarsipkan' : ''}'),
              trailing: PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'ubah') {
                    final n = await _isiNama(context, 'Ubah nama pos', x.nama);
                    if (n != null && n.isNotEmpty) await Repo.i.ubahPos(x, nama: n);
                  } else if (v == 'arsip') {
                    if (!x.arsip && Repo.i.posAktif.length <= 1) {
                      if (context.mounted) pesan(context, 'Minimal satu pos harus aktif.');
                      return;
                    }
                    if (x.arsip &&
                        Repo.i.posAktif.length >= batasPosGratis &&
                        !await butuhPro(context, 'Lebih dari $batasPosGratis pos dana')) {
                      return;
                    }
                    await Repo.i.ubahPos(x, arsip: !x.arsip);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'ubah', child: Text('Ubah nama')),
                  PopupMenuItem(value: 'arsip', child: Text(x.arsip ? 'Aktifkan lagi' : 'Arsipkan')),
                ],
              ),
            ),
        ]),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _tambah(context),
          icon: const Icon(Icons.add),
          label: const Text('Pos baru'),
        ),
      ),
    );
  }
}
