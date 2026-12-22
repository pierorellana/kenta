import 'package:flutter/widgets.dart';

import 'src/storage_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Fails loudly at start-up if the database cannot be opened.
  final storage = await openKentaStorage();
  await storage.groups.countTowardFreeLimit();
  runApp(const KentaApp());
}

/// Raíz de la app. En el Hito 4 se reemplaza por el router real.
///
/// Usa `WidgetsApp` (sin Material ni Cupertino): los componentes visuales son
/// propios y viven en `core_ui`.
class KentaApp extends StatelessWidget {
  const KentaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      title: 'Kenta',
      color: const Color(0xFF40584A),
      debugShowCheckedModeBanner: false,
      pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (c, _, _) => builder(c),
      ),
      home: const ColoredBox(
        color: Color(0xFFFFFFFF),
        child: Center(
          child: Text(
            'Kenta',
            textDirection: TextDirection.ltr,
            style: TextStyle(
              color: Color(0xFF283B32),
              fontSize: 34,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
