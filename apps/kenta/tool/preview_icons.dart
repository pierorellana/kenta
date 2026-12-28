// Draws every KentaIcon in a grid, to look at them.
//   KENTA_SHOTS=dir fvm flutter test tool/preview_icons.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:core_ui/core_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('icons', (tester) async {
    final key = GlobalKey();
    tester.view.physicalSize = const Size(1200, 600);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          key: key,
          child: ColoredBox(
            color: const Color(0xFF17191D),
            child: Wrap(
              children: [
                for (final i in KentaIcon.values)
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: KentaIconView(
                      i,
                      color: const Color(0xFFECE6DC),
                      size: 64,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      final b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img = await b.toImage(pixelRatio: 1);
      final d = await img.toByteData(format: ui.ImageByteFormat.png);
      final dir = Platform.environment['KENTA_SHOTS']!;
      File('$dir/icons.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(d!.buffer.asUint8List());
    });
  });
}
