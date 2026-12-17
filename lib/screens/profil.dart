import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../main.dart';
import '../repo.dart';
import '../util.dart';

/// Profil masjid. Saat [awal], tampil sebagai layar perkenalan pertama kali.
class ProfilPage extends StatefulWidget {
  final bool awal;
  const ProfilPage({super.key, this.awal = false});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  final _nama = TextEditingController(text: Repo.i.sudahPerkenalan ? Repo.i.namaMasjid : '');
  final _alamat = TextEditingController(text: Repo.i.alamat);
  String? _logo = Repo.i.logo;
  bool _hapusLogo = false;

  Future<void> _pilihLogo() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 512, imageQuality: 90);
    if (f == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final tujuan = p.join(dir.path, 'logo_${DateTime.now().millisecondsSinceEpoch}${p.extension(f.path)}');
    await File(f.path).copy(tujuan);
    setState(() {
      _logo = tujuan;
      _hapusLogo = false;
    });
  }

  Future<void> _simpan() async {
    if (_nama.text.trim().isEmpty) {
      pesan(context, 'Isi nama masjid atau musala dulu.');
      return;
    }
    await Repo.i.simpanProfil(nama: _nama.text, alamat: _alamat.text, logo: _logo, hapusLogo: _hapusLogo);
    if (!mounted) return;
    if (widget.awal) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const Kerangka()));
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.awal ? null : AppBar(title: const Text('Profil masjid')),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          if (widget.awal) ...[
            const SizedBox(height: 24),
            const Icon(Icons.mosque, size: 72, color: hijau),
            const SizedBox(height: 12),
            Text('Assalamu\'alaikum', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            const Text(
              'Kas Masjid membantu bendahara mencatat kas, memisahkan dana, dan membagikan laporan ke jamaah. '
              'Semua data tersimpan di HP ini, tanpa perlu daftar akun.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
          ],
          TextField(
            controller: _nama,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nama masjid / musala', hintText: 'Masjid Al-Ikhlas'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _alamat,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Alamat (boleh dikosongkan)'),
          ),
          const SizedBox(height: 14),
          Row(children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: hijau.withValues(alpha: 0.1),
              backgroundImage: (!_hapusLogo && _logo != null && File(_logo!).existsSync()) ? FileImage(File(_logo!)) : null,
              child: (!_hapusLogo && _logo != null) ? null : const Icon(Icons.mosque, color: hijau),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text('Logo tampil di laporan Pro dan mode TV.', style: TextStyle(color: Colors.grey.shade700)),
            ),
            TextButton(onPressed: _pilihLogo, child: const Text('Pilih logo')),
            if (_logo != null && !_hapusLogo)
              IconButton(
                tooltip: 'Hapus logo',
                onPressed: () => setState(() => _hapusLogo = true),
                icon: const Icon(Icons.close),
              ),
          ]),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: _simpan,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            child: Text(widget.awal ? 'Mulai' : 'Simpan'),
          ),
        ]),
      ),
    );
  }
}
