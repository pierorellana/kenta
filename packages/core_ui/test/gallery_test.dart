import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';

/// Taps a chip of the gallery's control bar, scrolling it into view first.
Future<void> tapChip(WidgetTester tester, String label) async {
  final chip = find.text(label).first;
  await tester.ensureVisible(chip);
  await tester.pump();
  await tester.tap(chip);
}

void expectNoError(WidgetTester tester, String where) {
  final error = tester.takeException();
  if (error != null) {
    final text = error is FlutterError ? error.toStringDeep() : '$error';
    fail('$where: $text');
  }
}

void main() {
  for (final size in const [Size(390, 844), Size(320, 568)]) {
    for (final mode in const ['Claro', 'Oscuro']) {
      for (final scale in const ['100%', '130%']) {
        testWidgets(
          'the gallery builds without overflow: $mode, $scale, ${size.width.toInt()}x${size.height.toInt()}',
          (tester) async {
            await pumpKenta(tester, const ComponentGalleryScreen(), size: size);
            await tapChip(tester, mode);
            await tapChip(tester, scale);
            await tester.pump();
            await tester.pump(const Duration(seconds: 2));
            expectNoError(tester, 'gallery');
            // It can be scrolled to its end without errors.
            final scrollable = find.byType(SingleChildScrollView).last;
            await tester.drag(scrollable, const Offset(0, -3000));
            await tester.pump(const Duration(milliseconds: 500));
            expect(tester.takeException(), isNull, reason: 'scrolled');
          },
        );
      }
    }
  }

  testWidgets(
    'reduce motion: everything is in its final state at the first frame',
    (tester) async {
      await pumpKenta(tester, const ComponentGalleryScreen());
      await tapChip(tester, 'Reducir mov.');
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    },
  );
}
