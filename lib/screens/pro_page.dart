import 'package:flutter/material.dart';

import '../pro.dart';
import '../util.dart';

/// Membuka layar Pro bila belum aktif. Mengembalikan true bila Pro aktif.
Future<bool> butuhPro(BuildContext context, String fitur) async {
  if (Pro.i.aktif) return true;
  await Navigator.push(context, MaterialPageRoute(builder: (_) => ProPage(fitur: fitur)));
  return Pro.i.aktif;
}

const _fiturPro = [
  (Icons.tv, 'Mode TV', 'Tampilkan saldo dan transaksi di layar masjid'),
  (Icons.volunteer_activism, 'Zakat fitrah', 'Catat muzakki, beras atau uang, dan penyaluran per asnaf'),
  (Icons.pets, 'Qurban', 'Daftar peserta, kelompok sapi, dan setoran cicilan'),
  (Icons.picture_as_pdf, 'Laporan PDF dan CSV', 'Siap cetak untuk rapat, lengkap dengan tanda tangan'),
  (Icons.calendar_month, 'Laporan tahunan', 'Ringkasan satu tahun penuh'),
  (Icons.account_balance_wallet, 'Pos dana tanpa batas', 'Versi gratis dibatasi $_batas pos aktif'),
  (Icons.verified, 'Logo masjid di laporan', 'Tanpa tulisan "dibuat dengan aplikasi"'),
];
const _batas = 3;

class ProPage extends StatefulWidget {
  final String? fitur;
  const ProPage({super.key, this.fitur});

  @override
  State<ProPage> createState() => _ProPageState();
}

class _ProPageState extends State<ProPage> {
  Paket _pilih = Paket.tahunan;

  @override
  void initState() {
    super.initState();
    Pro.i.info = null;
    Pro.i.galat = null;
    // muatPenawaran memberi tahu pendengar: jangan dipanggil di tengah build.
    WidgetsBinding.instance.addPostFrameCallback((_) => Pro.i.muatPenawaran());
  }

  Future<void> _masukkanKode() async {
    final ctrl = TextEditingController();
    final kode = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Kode akses'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(hintText: 'KM-XXXX-XXXX-XXXX'),
          onSubmitted: (v) => Navigator.pop(c, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, ctrl.text), child: const Text('Pakai')),
        ],
      ),
    );
    ctrl.dispose();
    if (kode == null || kode.trim().isEmpty || !mounted) return;
    final ok = await Pro.i.pakaiKode(kode);
    if (!ok && mounted) pesan(context, 'Kode tidak valid.');
  }

  String _label(Paket p) => switch (p) {
        Paket.bulanan => 'Bulanan',
        Paket.tahunan => 'Tahunan',
        Paket.selamanya => 'Selamanya',
      };

  String _keterangan(Penawaran o) => switch (o.paket) {
        Paket.bulanan => '${o.harga} / bulan${o.ujiCoba ? ' · gratis 7 hari pertama' : ''}',
        Paket.tahunan => '${o.harga} / tahun · paling hemat${o.ujiCoba ? ' · gratis 7 hari' : ''}',
        Paket.selamanya => '${o.harga} sekali bayar, tanpa langganan',
      };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Pro.i,
      builder: (context, _) {
        final pro = Pro.i;
        return Scaffold(
          appBar: AppBar(title: const Text('Kas Masjid Pro')),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            if (widget.fitur != null && !pro.aktif)
              Card(
                color: emas.withValues(alpha: 0.15),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text('${widget.fitur} adalah fitur Pro.', style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            if (pro.aktif)
              Card(
                color: hijau.withValues(alpha: 0.1),
                child: ListTile(
                  leading: const Icon(Icons.verified, color: hijau, size: 36),
                  title: const Text('Pro aktif', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(switch (pro.jenis) {
                    'selamanya' => 'Pembelian selamanya. Jazakallah khairan.',
                    'kode' => 'Diaktifkan dengan kode akses.',
                    _ => 'Langganan dikelola di Google Play > Pembayaran & langganan.',
                  }),
                ),
              ),
            const SizedBox(height: 8),
            for (final f in _fiturPro)
              ListTile(
                dense: true,
                leading: Icon(f.$1, color: hijau),
                title: Text(f.$2, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(f.$3),
              ),
            const Divider(height: 24),
            if (!pro.aktif) ...[
              if (pro.memuat) const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator())),
              for (final p in Paket.values)
                if (pro.penawaran[p] != null)
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: _pilih == p ? hijau : Colors.grey.shade300, width: _pilih == p ? 2 : 1),
                    ),
                    child: ListTile(
                      onTap: () => setState(() => _pilih = p),
                      leading: Icon(_pilih == p ? Icons.radio_button_checked : Icons.radio_button_off, color: hijau),
                      title: Row(children: [
                        Text(_label(p), style: const TextStyle(fontWeight: FontWeight.bold)),
                        if (p == Paket.tahunan)
                          Container(
                            margin: const EdgeInsets.only(left: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: emas, borderRadius: BorderRadius.circular(6)),
                            child: const Text('Terlaris', style: TextStyle(fontSize: 11, color: Colors.white)),
                          ),
                      ]),
                      subtitle: Text(_keterangan(pro.penawaran[p]!)),
                    ),
                  ),
              if (pro.galat != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(pro.galat!, style: const TextStyle(color: merah)),
                ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: pro.penawaran[_pilih] == null ? null : () => pro.beli(_pilih),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                child: Text(pro.penawaran[_pilih]?.ujiCoba == true ? 'Coba gratis 7 hari' : 'Lanjutkan'),
              ),
              TextButton(onPressed: pro.pulihkan, child: const Text('Pulihkan pembelian')),
              TextButton(onPressed: _masukkanKode, child: const Text('Punya kode akses?')),
              const Text(
                'Pembayaran lewat Google Play. Langganan diperpanjang otomatis dan bisa dibatalkan kapan saja '
                'di Google Play. Pencatatan kas tetap gratis selamanya.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
            if (pro.info != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(pro.info!, textAlign: TextAlign.center, style: const TextStyle(color: hijau)),
              ),
          ]),
        );
      },
    );
  }
}
