// Draws the launcher icons from the same geometry as `KentaLogo` and writes
// them into the iOS and Android projects.
//
//   fvm flutter test tool/render_icons.dart      (in apps/kenta)
//
// Not part of the test suite (no `_test` suffix).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:core_ui/core_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _png(
  String path,
  int px,
  KentaLogoTile? tile, // null: only the plum background, without the "K"
) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final size = ui.Size.square(px.toDouble());
  if (tile == null) {
    canvas.drawRect(
      ui.Offset.zero & size,
      ui.Paint()
        ..shader = ui.Gradient.linear(
          ui.Offset.zero,
          ui.Offset(0, px.toDouble()),
          const [ui.Color(0xFF3E2A4A), ui.Color(0xFF2B1C33)],
        ),
    );
  } else {
    KentaLogoPainter(tile).paint(canvas, size);
  }
  final image = await recorder.endRecording().toImage(px, px);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}

void main() {
  testWidgets('launcher icons', (tester) async {
    await tester.runAsync(() async {
      // iOS: every size, full square (the system rounds the corners). The
      // renderer writes RGBA, but the tile covers every pixel (opaque).
      final ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
      for (final f in Directory(ios).listSync().whereType<File>()) {
        final m = RegExp(r'Icon-App-([\d.]+)x[\d.]+@(\d)x\.png')
            .firstMatch(f.uri.pathSegments.last);
        if (m == null) continue;
        final px = (double.parse(m.group(1)!) * int.parse(m.group(2)!)).round();
        await _png(f.path, px, KentaLogoTile.square);
      }
      // Android: adaptive layers (108 dp) and classic icons (48 dp).
      const res = 'android/app/src/main/res';
      const densities = {
        'mdpi': 1.0,
        'hdpi': 1.5,
        'xhdpi': 2.0,
        'xxhdpi': 3.0,
        'xxxhdpi': 4.0,
      };
      for (final d in densities.entries) {
        final layer = (108 * d.value).round();
        await _png(
          '$res/drawable-${d.key}/ic_launcher_foreground.png',
          layer,
          KentaLogoTile.none,
        );
        await _png(
          '$res/drawable-${d.key}/ic_launcher_background.png',
          layer,
          null,
        );
        await _png(
          '$res/mipmap-${d.key}/ic_launcher.png',
          (48 * d.value).round(),
          KentaLogoTile.rounded,
        );
      }
    });
  });
}
