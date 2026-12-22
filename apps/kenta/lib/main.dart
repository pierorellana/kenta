import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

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
///
/// [showGallery] muestra la galería de componentes (herramienta de desarrollo)
/// en lugar de la pantalla vacía. Por defecto solo en debug, o en cualquier
/// build hecho con `--dart-define=KENTA_GALLERY=true`.
class KentaApp extends StatelessWidget {
  const KentaApp({this.showGallery = kShowComponentGallery, super.key});

  final bool showGallery;

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      title: 'Kenta',
      color: const Color(0xFF40584A),
      debugShowCheckedModeBanner: false,
      localizationsDelegates: KentaStrings.localizationsDelegates,
      supportedLocales: KentaStrings.supportedLocales,
      pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (c, _, _) => builder(c),
      ),
      home: KentaTheme(
        child: showGallery ? const _RemoteGallery() : const _EmptyHome(),
      ),
    );
  }
}

/// Development tool: lets a script open the gallery straight on a page, theme,
/// text size and motion setting by writing a small JSON file, to take
/// screenshots of every screen without tapping. iOS does not pass environment
/// variables or arguments to Dart, so the file is the channel.
///
/// File: `<temporary directory>/kenta_gallery.json`, for example
/// `{"page":"groups","theme":"dark","scale":1.3,"reduce":true}`. It is read
/// once a second while the gallery is on screen; no file means defaults.
class _RemoteGallery extends StatefulWidget {
  const _RemoteGallery();

  @override
  State<_RemoteGallery> createState() => _RemoteGalleryState();
}

class _RemoteGalleryState extends State<_RemoteGallery> {
  String _raw = '';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _poll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _poll() async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/kenta_gallery.json');
      final raw = file.existsSync() ? file.readAsStringSync() : '';
      if (raw != _raw && mounted) setState(() => _raw = raw);
    } on Object {
      // Never break the app because of a development aid.
    }
  }

  @override
  Widget build(BuildContext context) {
    Map<String, dynamic> config = const {};
    if (_raw.isNotEmpty) {
      try {
        config = jsonDecode(_raw) as Map<String, dynamic>;
      } on FormatException {
        config = const {};
      }
    }
    return ComponentGalleryScreen(
      key: ValueKey(_raw),
      initialPage: config['page'] as String? ?? 'components',
      initialTheme: config['theme'] as String? ?? 'system',
      initialTextScale: (config['scale'] as num?)?.toDouble() ?? 1,
      initialReduceMotion: config['reduce'] as bool? ?? false,
    );
  }
}

class _EmptyHome extends StatelessWidget {
  const _EmptyHome();

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    return ColoredBox(
      color: theme.palette.background,
      child: Center(
        child: Text(
          'Kenta',
          textDirection: TextDirection.ltr,
          style: theme.text.largeTitle.copyWith(color: theme.palette.brandDeep),
        ),
      ),
    );
  }
}
