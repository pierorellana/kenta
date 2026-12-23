import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

/// The common expense is amount, concept, who paid and who shares it. The
/// rest is one tap away, not in the way.
void main() {
  testWidgets('a new expense hides the extras behind "Más opciones"', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage);
    await tapText(tester, 'Viaje a Cuenca');
    await tapText(tester, 'Añadir gasto');

    for (final hidden in [
      'Moneda',
      'Nota',
      'Añadir foto del recibo',
      'CATEGORÍA',
    ]) {
      expect(find.text(hidden), findsNothing, reason: hidden);
    }
    for (final shown in ['Concepto', 'Pagó', 'Fecha', 'Dividir entre']) {
      expect(find.text(shown), findsOneWidget, reason: shown);
    }

    await tapText(tester, 'Más opciones');
    for (final shown in [
      'Moneda',
      'Nota',
      'Añadir foto del recibo',
      'CATEGORÍA',
    ]) {
      expect(find.text(shown), findsOneWidget, reason: shown);
    }
    await tapText(tester, 'Menos opciones');
    expect(find.text('Nota'), findsNothing);
  });

  testWidgets('the split line says what happens, with the share of each', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage);
    await tapText(tester, 'Viaje a Cuenca');
    await tapText(tester, 'Añadir gasto');
    await typeInto(tester, 0, '80');
    expect(find.text(r'4 partes iguales · $20.00 c/u'), findsOneWidget);
  });

  testWidgets('the common expense is saved with amount and concept only', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    final groupId = await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage);
    await tapText(tester, 'Viaje a Cuenca');
    await tapText(tester, 'Añadir gasto');
    await typeInto(tester, 0, '12');
    await typeInto(tester, 1, 'Café');
    await tapText(tester, 'Guardar gasto');
    final saved = (await tester.runAsync(
      () => storage.expenses.list(groupId),
    ))!;
    final cafe = saved.firstWhere((e) => e.expense.description == 'Café');
    expect(cafe.expense.amountMinor, 1200);
    expect(cafe.shares, hasLength(4));
  });

  testWidgets('editing an expense that has a note opens the extras', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage);
    await tapText(tester, 'Viaje a Cuenca');
    await tapText(tester, 'Añadir gasto');
    await typeInto(tester, 0, '5');
    await typeInto(tester, 1, 'Pan');
    await tapText(tester, 'Más opciones');
    await typeInto(tester, 2, 'sin gluten');
    await tapText(tester, 'Guardar gasto');

    await tapText(tester, 'Pan');
    expect(find.text('Editar gasto'), findsOneWidget);
    expect(find.text('Nota'), findsOneWidget);
    expect(find.text('Menos opciones'), findsOneWidget);
  });
}
