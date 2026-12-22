import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

/// Checks one screen against the platform guidelines: touch targets of at
/// least 44 px, a label on everything that can be tapped, and text contrast.
Future<void> checkScreen(WidgetTester tester, String name) async {
  await expectLater(
    tester,
    meetsGuideline(iOSTapTargetGuideline),
    reason: '$name: tap targets',
  );
  await expectLater(
    tester,
    meetsGuideline(labeledTapTargetGuideline),
    reason: '$name: labels',
  );
  await expectLater(
    tester,
    meetsGuideline(textContrastGuideline),
    reason: '$name: contrast',
  );
}

Future<void> walk(WidgetTester tester) async {
  await checkScreen(tester, 'home');
  await tapText(tester, 'Nuevo grupo');
  await checkScreen(tester, 'new group');
  await tapText(tester, 'Cancelar');

  await tapText(tester, 'Viaje a Cuenca');
  await checkScreen(tester, 'expenses');
  await tapText(tester, 'Saldos');
  await checkScreen(tester, 'balances');
  await tapText(tester, 'Gastos');
  await tapText(tester, 'Añadir gasto');
  await checkScreen(tester, 'new expense');
  await typeInto(tester, 1, 'Taxi');
  await checkScreen(tester, 'new expense with a concept');
}

Future<void> walkMore(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('Ajustes').first);
  await settle(tester);
  await checkScreen(tester, 'settings');
  await tapText(tester, 'Desbloquear Kenta Pro');
  await checkScreen(tester, 'paywall');
  await tester.tap(find.bySemanticsLabel('Cerrar').first);
  await settle(tester);
  tester.state<NavigatorState>(find.byType(Navigator)).pop();
  await settle(tester);

  await tapText(tester, 'Viaje a Cuenca');
  await tester.tap(find.bySemanticsLabel('Más opciones').first);
  await settle(tester);
  await checkScreen(tester, 'group menu');
  await tapText(tester, 'Compartir resumen');
  await checkScreen(tester, 'share summary');
  await tester.tap(find.bySemanticsLabel(RegExp('Viaje a Cuenca')).first);
  await settle(tester);
  await tester.tap(find.bySemanticsLabel('Más opciones').first);
  await settle(tester);
  await tapText(tester, 'Personas y datos de pago');
  await checkScreen(tester, 'people');
}

void main() {
  for (final theme in ['light', 'dark']) {
    testWidgets('screens meet the accessibility guidelines ($theme)', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await seedGroup(tester, storage);
      await pumpKentaApp(tester, storage, themeMode: theme);
      await walk(tester);
      handle.dispose();
    });
  }

  testWidgets('settings, paywall, share and people meet the guidelines', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage);
    await walkMore(tester);
    handle.dispose();
  });
}
