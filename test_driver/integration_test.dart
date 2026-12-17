import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Dijalankan di server GitHub Actions: menyimpan screenshot dari emulator ke folder screenshot/.
Future<void> main() => integrationDriver(
      writeResponseOnFailure: true,
      onScreenshot: (String nama, List<int> png, [Map<String, Object?>? _]) async {
        final f = File('screenshot/$nama.png');
        await f.create(recursive: true);
        await f.writeAsBytes(png);
        return true;
      },
      responseDataCallback: (Map<String, dynamic>? data) async {
        final laporan = (data?['laporan'] as List?)?.join('\n') ?? '';
        await File('screenshot/LAPORAN.txt').create(recursive: true);
        await File('screenshot/LAPORAN.txt').writeAsString(laporan);
        stdout.writeln('\n===== LAPORAN =====\n$laporan\n===================');
      },
    );
