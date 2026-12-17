import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

/// Batas pos dana aktif untuk pengguna gratis.
const batasPosGratis = 3;

class Pos {
  final int id;
  String nama;
  bool arsip;
  Pos(this.id, this.nama, this.arsip);
}

class Trx {
  final int id;
  DateTime tanggal;
  bool masuk;
  int nominal;
  int posId;
  String ket;
  String? foto;
  Trx(this.id, this.tanggal, this.masuk, this.nominal, this.posId, this.ket, this.foto);

  int get bertanda => masuk ? nominal : -nominal;
}

class Muzakki {
  final int id;
  int tahun;
  String nama;
  int jiwa;
  bool beras;
  int uang;
  double kg;
  DateTime tanggal;
  Muzakki(this.id, this.tahun, this.nama, this.jiwa, this.beras, this.uang, this.kg, this.tanggal);
}

const asnaf = ['Fakir', 'Miskin', 'Amil', 'Mualaf', 'Riqab', 'Gharimin', 'Fisabilillah', 'Ibnu Sabil'];

class Penyaluran {
  final int id;
  int tahun;
  String nama;
  String golongan;
  int uang;
  double kg;
  DateTime tanggal;
  Penyaluran(this.id, this.tahun, this.nama, this.golongan, this.uang, this.kg, this.tanggal);
}

class Qurban {
  final int id;
  int tahun;
  String nama;
  String hewan; // Sapi / Kambing
  String kelompok;
  int harga;
  int dibayar;
  Qurban(this.id, this.tahun, this.nama, this.hewan, this.kelompok, this.harga, this.dibayar);

  bool get lunas => dibayar >= harga;
}

class Ringkasan {
  int awal = 0, masuk = 0, keluar = 0;
  int get akhir => awal + masuk - keluar;
}

/// Semua data disimpan di HP (SQLite) dan dimuat ke memori: data satu masjid kecil.
class Repo extends ChangeNotifier {
  Repo._();
  static final i = Repo._();

  late Database _db;
  late SharedPreferences _pref;

  final List<Pos> pos = [];
  final List<Trx> trx = []; // urut terbaru dulu
  final List<Muzakki> muzakki = [];
  final List<Penyaluran> penyaluran = [];
  final List<Qurban> qurban = [];

  // ---------- Pengaturan ----------
  String get namaMasjid => _pref.getString('nama') ?? 'Masjid Kita';
  String get alamat => _pref.getString('alamat') ?? '';
  String? get logo => _pref.getString('logo');
  int get fitrahUang => _pref.getInt('fitrah_uang') ?? 45000;
  double get fitrahKg => _pref.getDouble('fitrah_kg') ?? 2.5;
  String get teksBerjalan =>
      _pref.getString('teks_tv') ?? 'Laporan kas ditampilkan untuk transparansi kepada jamaah.';
  bool get sudahPerkenalan => _pref.getBool('kenal') ?? false;

  Future<void> simpanProfil({required String nama, required String alamat, String? logo, bool hapusLogo = false}) async {
    await _pref.setString('nama', nama.trim().isEmpty ? 'Masjid Kita' : nama.trim());
    await _pref.setString('alamat', alamat.trim());
    if (hapusLogo) {
      await _pref.remove('logo');
    } else if (logo != null) {
      await _pref.setString('logo', logo);
    }
    await _pref.setBool('kenal', true);
    notifyListeners();
  }

  Future<void> simpanFitrah(int uang, double kg) async {
    await _pref.setInt('fitrah_uang', uang);
    await _pref.setDouble('fitrah_kg', kg);
    notifyListeners();
  }

  Future<void> simpanTeksBerjalan(String s) async {
    await _pref.setString('teks_tv', s.trim());
    notifyListeners();
  }

  SharedPreferences get pref => _pref;

  // ---------- Buka database ----------
  Future<void> buka() async {
    _pref = await SharedPreferences.getInstance();
    _db = await openDatabase(
      p.join(await getDatabasesPath(), 'kas_masjid.db'),
      version: 1,
      onCreate: (db, v) async {
        await db.execute('CREATE TABLE pos(id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT, arsip INTEGER DEFAULT 0)');
        await db.execute('CREATE TABLE trx(id INTEGER PRIMARY KEY AUTOINCREMENT, tanggal TEXT, masuk INTEGER, '
            'nominal INTEGER, pos_id INTEGER, ket TEXT, foto TEXT)');
        await db.execute('CREATE TABLE muzakki(id INTEGER PRIMARY KEY AUTOINCREMENT, tahun INTEGER, nama TEXT, '
            'jiwa INTEGER, beras INTEGER, uang INTEGER, kg REAL, tanggal TEXT)');
        await db.execute('CREATE TABLE penyaluran(id INTEGER PRIMARY KEY AUTOINCREMENT, tahun INTEGER, nama TEXT, '
            'golongan TEXT, uang INTEGER, kg REAL, tanggal TEXT)');
        await db.execute('CREATE TABLE qurban(id INTEGER PRIMARY KEY AUTOINCREMENT, tahun INTEGER, nama TEXT, '
            'hewan TEXT, kelompok TEXT, harga INTEGER, dibayar INTEGER)');
        for (final n in ['Operasional', 'Pembangunan', 'Anak Yatim']) {
          await db.insert('pos', {'nama': n});
        }
      },
    );
    await _muat();
  }

  Future<void> _muat() async {
    pos
      ..clear()
      ..addAll((await _db.query('pos', orderBy: 'id')).map((r) => Pos(r['id'] as int, r['nama'] as String, r['arsip'] == 1)));
    trx
      ..clear()
      ..addAll((await _db.query('trx', orderBy: 'tanggal DESC, id DESC')).map(_keTrx));
    muzakki
      ..clear()
      ..addAll((await _db.query('muzakki', orderBy: 'tanggal DESC, id DESC')).map((r) => Muzakki(
          r['id'] as int,
          r['tahun'] as int,
          r['nama'] as String,
          r['jiwa'] as int,
          r['beras'] == 1,
          r['uang'] as int,
          (r['kg'] as num).toDouble(),
          DateTime.parse(r['tanggal'] as String))));
    penyaluran
      ..clear()
      ..addAll((await _db.query('penyaluran', orderBy: 'tanggal DESC, id DESC')).map((r) => Penyaluran(
          r['id'] as int,
          r['tahun'] as int,
          r['nama'] as String,
          r['golongan'] as String,
          r['uang'] as int,
          (r['kg'] as num).toDouble(),
          DateTime.parse(r['tanggal'] as String))));
    qurban
      ..clear()
      ..addAll((await _db.query('qurban', orderBy: 'kelompok, id')).map((r) => Qurban(r['id'] as int, r['tahun'] as int,
          r['nama'] as String, r['hewan'] as String, r['kelompok'] as String, r['harga'] as int, r['dibayar'] as int)));
    notifyListeners();
  }

  Trx _keTrx(Map<String, Object?> r) => Trx(r['id'] as int, DateTime.parse(r['tanggal'] as String), r['masuk'] == 1,
      r['nominal'] as int, r['pos_id'] as int, (r['ket'] as String?) ?? '', r['foto'] as String?);

  static String _iso(DateTime d) => DateTime(d.year, d.month, d.day).toIso8601String().substring(0, 10);

  // ---------- Pos dana ----------
  List<Pos> get posAktif => pos.where((e) => !e.arsip).toList();
  Pos? posById(int id) => pos.where((e) => e.id == id).firstOrNull;
  String namaPos(int id) => posById(id)?.nama ?? '(pos terhapus)';

  Future<void> tambahPos(String nama) async {
    await _db.insert('pos', {'nama': nama.trim()});
    await _muat();
  }

  Future<void> ubahPos(Pos x, {String? nama, bool? arsip}) async {
    await _db.update('pos', {'nama': (nama ?? x.nama).trim(), 'arsip': (arsip ?? x.arsip) ? 1 : 0},
        where: 'id = ?', whereArgs: [x.id]);
    await _muat();
  }

  // ---------- Transaksi ----------
  Map<String, Object?> _trxMap(DateTime tanggal, bool masuk, int nominal, int posId, String ket, String? foto) => {
        'tanggal': _iso(tanggal),
        'masuk': masuk ? 1 : 0,
        'nominal': nominal,
        'pos_id': posId,
        'ket': ket.trim(),
        'foto': foto,
      };

  Future<void> simpanTrx({int? id, required DateTime tanggal, required bool masuk, required int nominal,
      required int posId, required String ket, String? foto}) async {
    final m = _trxMap(tanggal, masuk, nominal, posId, ket, foto);
    if (id == null) {
      await _db.insert('trx', m);
    } else {
      await _db.update('trx', m, where: 'id = ?', whereArgs: [id]);
    }
    await _muat();
  }

  /// Pindah dana antar pos = dua catatan: keluar dari pos asal, masuk ke pos tujuan.
  Future<void> pindahDana(DateTime tanggal, int nominal, int dari, int ke, String ket) async {
    final batch = _db.batch();
    final k = ket.trim().isEmpty ? 'Pindah dana' : ket.trim();
    batch.insert('trx', _trxMap(tanggal, false, nominal, dari, '$k (ke ${namaPos(ke)})', null));
    batch.insert('trx', _trxMap(tanggal, true, nominal, ke, '$k (dari ${namaPos(dari)})', null));
    await batch.commit(noResult: true);
    await _muat();
  }

  Future<void> hapusTrx(int id) async {
    await _db.delete('trx', where: 'id = ?', whereArgs: [id]);
    await _muat();
  }

  int saldoPos(int posId, {DateTime? sebelum}) => trx
      .where((t) => t.posId == posId && (sebelum == null || t.tanggal.isBefore(sebelum)))
      .fold(0, (a, t) => a + t.bertanda);

  int get saldoTotal => trx.fold(0, (a, t) => a + t.bertanda);

  /// Ringkasan per pos untuk periode [mulai, akhir).
  Map<int, Ringkasan> ringkasan(DateTime mulai, DateTime akhir) {
    final hasil = <int, Ringkasan>{};
    for (final t in trx) {
      final r = hasil.putIfAbsent(t.posId, Ringkasan.new);
      if (t.tanggal.isBefore(mulai)) {
        r.awal += t.bertanda;
      } else if (t.tanggal.isBefore(akhir)) {
        if (t.masuk) {
          r.masuk += t.nominal;
        } else {
          r.keluar += t.nominal;
        }
      }
    }
    return hasil;
  }

  List<Trx> trxPeriode(DateTime mulai, DateTime akhir) =>
      trx.where((t) => !t.tanggal.isBefore(mulai) && t.tanggal.isBefore(akhir)).toList().reversed.toList();

  List<String> ketSering(bool masuk) {
    final hitung = <String, int>{};
    for (final t in trx.where((t) => t.masuk == masuk).take(300)) {
      if (t.ket.isEmpty || t.ket.contains('Pindah dana')) continue;
      hitung[t.ket] = (hitung[t.ket] ?? 0) + 1;
    }
    final urut = hitung.keys.toList()..sort((a, b) => hitung[b]!.compareTo(hitung[a]!));
    return urut.take(6).toList();
  }

  // ---------- Zakat fitrah ----------
  Future<void> simpanMuzakki(
      {int? id, required int tahun, required String nama, required int jiwa, required bool beras,
      required int uang, required double kg, required DateTime tanggal}) async {
    final m = {
      'tahun': tahun,
      'nama': nama.trim(),
      'jiwa': jiwa,
      'beras': beras ? 1 : 0,
      'uang': uang,
      'kg': kg,
      'tanggal': _iso(tanggal),
    };
    id == null ? await _db.insert('muzakki', m) : await _db.update('muzakki', m, where: 'id = ?', whereArgs: [id]);
    await _muat();
  }

  Future<void> simpanPenyaluran(
      {int? id, required int tahun, required String nama, required String golongan, required int uang,
      required double kg, required DateTime tanggal}) async {
    final m = {
      'tahun': tahun,
      'nama': nama.trim(),
      'golongan': golongan,
      'uang': uang,
      'kg': kg,
      'tanggal': _iso(tanggal),
    };
    id == null
        ? await _db.insert('penyaluran', m)
        : await _db.update('penyaluran', m, where: 'id = ?', whereArgs: [id]);
    await _muat();
  }

  Future<void> hapus(String tabel, int id) async {
    await _db.delete(tabel, where: 'id = ?', whereArgs: [id]);
    await _muat();
  }

  // ---------- Qurban ----------
  Future<void> simpanQurban(
      {int? id, required int tahun, required String nama, required String hewan, required String kelompok,
      required int harga, required int dibayar}) async {
    final m = {
      'tahun': tahun,
      'nama': nama.trim(),
      'hewan': hewan,
      'kelompok': kelompok.trim(),
      'harga': harga,
      'dibayar': dibayar,
    };
    id == null ? await _db.insert('qurban', m) : await _db.update('qurban', m, where: 'id = ?', whereArgs: [id]);
    await _muat();
  }

  // ---------- Cadangan (JSON) ----------
  static const _tabel = ['pos', 'trx', 'muzakki', 'penyaluran', 'qurban'];
  static const _kunciPref = ['nama', 'alamat', 'fitrah_uang', 'fitrah_kg', 'teks_tv'];

  Future<String> eksporJson() async {
    final data = <String, Object?>{'aplikasi': 'kas_masjid', 'versi': 1, 'dibuat': DateTime.now().toIso8601String()};
    for (final t in _tabel) {
      data[t] = await _db.query(t);
    }
    data['pengaturan'] = {for (final k in _kunciPref) if (_pref.get(k) != null) k: _pref.get(k)};
    return jsonEncode(data);
  }

  /// Mengganti seluruh data dengan isi cadangan. Melempar FormatException bila file bukan cadangan.
  Future<void> imporJson(String isi) async {
    final data = jsonDecode(isi);
    if (data is! Map || data['aplikasi'] != 'kas_masjid') {
      throw const FormatException('Bukan file cadangan Kas Masjid');
    }
    await _db.transaction((tx) async {
      for (final t in _tabel) {
        await tx.delete(t);
        for (final r in (data[t] as List? ?? [])) {
          await tx.insert(t, Map<String, Object?>.from(r as Map));
        }
      }
    });
    final peng = data['pengaturan'];
    if (peng is Map) {
      for (final e in peng.entries) {
        final v = e.value;
        if (v is String) await _pref.setString(e.key as String, v);
        if (v is int) await _pref.setInt(e.key as String, v);
        if (v is double) await _pref.setDouble(e.key as String, v);
      }
    }
    await _pref.setBool('kenal', true);
    await _muat();
  }
}
