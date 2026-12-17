import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'pro.dart';
import 'repo.dart';
import 'screens/beranda.dart';
import 'screens/laporan.dart';
import 'screens/lainnya.dart';
import 'screens/profil.dart';
import 'screens/transaksi.dart';
import 'util.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  await Repo.i.buka();
  await Pro.i.mulai();
  runApp(const KasMasjidApp());
}

class KasMasjidApp extends StatelessWidget {
  const KasMasjidApp({super.key});

  @override
  Widget build(BuildContext context) {
    final skema = ColorScheme.fromSeed(seedColor: hijau, primary: hijau);
    return MaterialApp(
      title: 'Kas Masjid',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: skema,
        useMaterial3: true,
        appBarTheme: const AppBarTheme(backgroundColor: hijau, foregroundColor: Colors.white),
        inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
        visualDensity: VisualDensity.standard,
      ),
      home: Repo.i.sudahPerkenalan ? const Kerangka() : const ProfilPage(awal: true),
    );
  }
}

class Kerangka extends StatefulWidget {
  const Kerangka({super.key});

  @override
  State<Kerangka> createState() => _KerangkaState();
}

class _KerangkaState extends State<Kerangka> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    const halaman = [BerandaPage(), TransaksiPage(), LaporanPage(), LainnyaPage()];
    return Scaffold(
      body: IndexedStack(index: _tab, children: halaman),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Beranda'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Transaksi'),
          NavigationDestination(icon: Icon(Icons.summarize_outlined), selectedIcon: Icon(Icons.summarize), label: 'Laporan'),
          NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view), label: 'Lainnya'),
        ],
      ),
    );
  }
}
