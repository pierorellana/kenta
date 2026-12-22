import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

/// Development tool: lets a script open the gallery straight on a page, theme,
/// text size and motion setting by writing a small JSON file, to take
/// screenshots of every screen without tapping. iOS does not pass environment
/// variables or arguments to Dart, so the file is the channel.
///
/// File: `<temporary directory>/kenta_gallery.json`, for example
/// `{"page":"groups","theme":"dark","scale":1.3,"reduce":true}`. It is read
/// once a second while the gallery is on screen; no file means defaults.
class RemoteGallery extends StatefulWidget {
  const RemoteGallery({super.key});

  @override
  State<RemoteGallery> createState() => RemoteGalleryState();
}

class RemoteGalleryState extends State<RemoteGallery> {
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
