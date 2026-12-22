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
  const pages = ['Componentes', 'Bienvenida', 'Grupos', 'Gastos', 'Saldos'];

  for (final size in const [Size(390, 844), Size(320, 568)]) {
    for (final mode in const ['Claro', 'Oscuro']) {
      for (final scale in const ['100%', '130%']) {
        testWidgets(
          'every page builds without overflow: $mode, $scale, ${size.width.toInt()}x${size.height.toInt()}',
          (tester) async {
            await pumpKenta(tester, const ComponentGalleryScreen(), size: size);
            await tapChip(tester, mode);
            await tapChip(tester, scale);
            for (final page in pages) {
              await tapChip(tester, page);
              await tester.pump();
              await tester.pump(const Duration(seconds: 2));
              expectNoError(tester, page);
              // The main page content can be scrolled to its end without errors.
              final scrollable = find.byType(SingleChildScrollView).last;
              await tester.drag(scrollable, const Offset(0, -3000));
              await tester.pump(const Duration(milliseconds: 500));
              expect(
                tester.takeException(),
                isNull,
                reason: '$page (scrolled)',
              );
            }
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
      await tapChip(tester, 'Grupos');
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text('Viaje a Montañita'), findsOneWidget);
    },
  );

  testWidgets('Gastos / Saldos selector switches screens', (tester) async {
    await pumpKenta(tester, const ComponentGalleryScreen());
    await tapChip(tester, 'Gastos');
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Hospedaje'), findsOneWidget);
    await tester.tap(find.text('Saldos').last);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Carla paga a Ana'), findsOneWidget);
    // Mark a payment as done: the counter goes from 3 to 2.
    expect(find.text('Faltan 3 pagos'), findsOneWidget);
    await tester.tap(find.byType(CheckRing).first);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Faltan 2 pagos'), findsOneWidget);
  });
}
