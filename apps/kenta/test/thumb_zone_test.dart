import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

/// Everything you tap all the time has to be where the thumb rests: in the
/// lower third of a 390 x 844 phone, and at least 44 px wide and tall.
void main() {
  const screen = Size(390, 844);

  void expectInThumbZone(WidgetTester tester, String label) {
    final finder = find.bySemanticsLabel(label).first;
    final rect = tester.getRect(finder);
    expect(
      rect.center.dy,
      greaterThan(screen.height * 2 / 3),
      reason: '"$label" must be in the lower third, is at ${rect.center.dy}',
    );
    expect(rect.width, greaterThanOrEqualTo(44), reason: '"$label" width');
    expect(rect.height, greaterThanOrEqualTo(44), reason: '"$label" height');
  }

  testWidgets('Home: new group and settings are in the lower third', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage);
    expectInThumbZone(tester, 'Nuevo grupo');
    expectInThumbZone(tester, 'Ajustes');
  });

  testWidgets('Group: back, tabs and add expense are in the lower third', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage);
    await tapText(tester, 'Viaje a Cuenca');
    for (final label in [
      'Grupos',
      'Gastos',
      'Añadir gasto',
      'Saldos',
      'Personas',
    ]) {
      expectInThumbZone(tester, label);
    }
  });

  testWidgets('Group: the three tabs switch the content', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage);
    await tapText(tester, 'Viaje a Cuenca');
    expect(find.text('Total del grupo'), findsOneWidget);

    await tapText(tester, 'Saldos');
    expect(find.text('Tu saldo'), findsOneWidget);
    expect(find.text('Total del grupo'), findsNothing);

    await tapText(tester, 'Personas');
    expect(find.text('Sin dato de pago'), findsWidgets);
    expect(find.text('Archivar grupo'), findsOneWidget);

    await tapText(tester, 'Gastos');
    expect(find.text('Total del grupo'), findsOneWidget);
  });

  testWidgets('Group: the back item of the bar goes home', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage);
    await tapText(tester, 'Viaje a Cuenca');
    await tester.tap(find.bySemanticsLabel('Grupos').first);
    await settle(tester);
    expect(find.text('TUS GRUPOS'), findsOneWidget);
  });

  testWidgets('Forms and secondary screens: save/close and exit are low', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage);

    // Settings.
    await tester.tap(find.bySemanticsLabel('Ajustes').first);
    await settle(tester);
    expectInThumbZone(tester, 'Listo');
    expect(find.text('Grupos'), findsNothing, reason: 'no back link on top');
    await tapText(tester, 'Listo');

    // New group.
    await tapText(tester, 'Nuevo grupo');
    expectInThumbZone(tester, 'Cancelar');
    await tapText(tester, 'Cancelar');

    // Expense form.
    await tapText(tester, 'Viaje a Cuenca');
    await tapText(tester, 'Añadir gasto');
    expectInThumbZone(tester, 'Guardar gasto');
    expectInThumbZone(tester, 'Cancelar');
    await tapText(tester, 'Cancelar');

    // Person editor and share summary.
    await tapText(tester, 'Saldos');
    await tapText(tester, 'Compartir resumen');
    expectInThumbZone(tester, 'Listo');
    await tapText(tester, 'Listo');
    await tapText(tester, 'Personas');
    await tapText(tester, 'Añadir persona');
    expectInThumbZone(tester, 'Guardar');
    expectInThumbZone(tester, 'Cancelar');
  });
}
