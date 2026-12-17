import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

const hijau = Color(0xFF0F766E);
const hijauTua = Color(0xFF064E3B);
const emas = Color(0xFFD4A017);
const merah = Color(0xFFB91C1C);

final _angka = NumberFormat.decimalPattern('id');

String rp(num n) => '${n < 0 ? '-' : ''}Rp${_angka.format(n.abs().round())}';
String angka(num n) => _angka.format(n);
String kg(double n) => '${NumberFormat('#,##0.##', 'id').format(n)} kg';

String tgl(DateTime d) => DateFormat('d MMM yyyy', 'id_ID').format(d);
String tglPendek(DateTime d) => DateFormat('d MMM', 'id_ID').format(d);
String tglPanjang(DateTime d) => DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(d);
String bulanTahun(DateTime d) => DateFormat('MMMM yyyy', 'id_ID').format(d);

DateTime hariIni() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

/// Jumat terakhir (hari ini bila hari ini Jumat).
DateTime jumatTerakhir() {
  final d = hariIni();
  final mundur = (d.weekday - DateTime.friday + 7) % 7;
  return d.subtract(Duration(days: mundur));
}

int angkaDari(String s) => int.tryParse(s.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

/// Memformat isian nominal menjadi 1.250.000 saat diketik.
class RupiahFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue lama, TextEditingValue baru) {
    final n = angkaDari(baru.text);
    if (n == 0) return const TextEditingValue(text: '');
    final teks = _angka.format(n);
    return TextEditingValue(text: teks, selection: TextSelection.collapsed(offset: teks.length));
  }
}

void pesan(BuildContext context, String teks) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(teks)));
}

Future<bool> yakin(BuildContext context, String judul, String isi, {String ya = 'Hapus'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(judul),
      content: Text(isi),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(ya)),
      ],
    ),
  );
  return r ?? false;
}

class Kosong extends StatelessWidget {
  final IconData ikon;
  final String teks;
  const Kosong(this.ikon, this.teks, {super.key});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(ikon, size: 56, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            Text(teks, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade600)),
          ]),
        ),
      );
}
