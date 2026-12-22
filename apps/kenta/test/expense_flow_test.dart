import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).first);
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tap(find.text(text).hitTestable().first);
  await settle(tester);
}

Future<void> typeInto(WidgetTester tester, int fieldIndex, String text) async {
  await tester.enterText(find.byType(EditableText).at(fieldIndex), text);
  await tester.pump(const Duration(milliseconds: 50));
}

bool saveEnabled(WidgetTester tester) =>
    tester
        .widget<PrimaryButton>(
          find.widgetWithText(PrimaryButton, 'Guardar gasto'),
        )
        .onPressed !=
    null;

void main() {
  testWidgets('the form says what is missing and only then lets you save', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage);
    await tapText(tester, 'Viaje a Cuenca');
    await tapText(tester, 'Añadir gasto');

    expect(saveEnabled(tester), isFalse);
    await typeInto(tester, 0, '10');
    expect(find.text('Escribe un concepto'), findsOneWidget);
    expect(saveEnabled(tester), isFalse);
    await typeInto(tester, 1, 'Taxi');
    expect(find.text('Escribe un concepto'), findsNothing);
    expect(saveEnabled(tester), isTrue);

    // A third decimal is not accepted (USD has two).
    await typeInto(tester, 0, '10.99');
    await typeInto(tester, 0, '10.999');
    expect(find.text('10.99'), findsOneWidget);
  });

  testWidgets('several payers and an exact split, checked live', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    final groupId = await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage);
    await tapText(tester, 'Viaje a Cuenca');
    await tapText(tester, 'Añadir gasto');
    await typeInto(tester, 0, '60');
    await typeInto(tester, 1, 'Taxi');

    // Two payers: Tú 40 and Ana 20.
    await tapText(tester, 'Pagó');
    await tester.tap(find.byType(KentaSwitch));
    await settle(tester);
    await tapText(tester, 'Ana');
    expect(find.byType(EditableText), findsNWidgets(2));
    await typeInto(tester, 0, '40');
    expect(find.text(r'Faltan $20.00'), findsOneWidget);
    await typeInto(tester, 1, '20');
    expect(find.text('La suma coincide'), findsOneWidget);
    await tapText(tester, 'Listo');
    expect(find.text('2 personas'), findsOneWidget);

    // Exact split: Tú 30, Ana 20, Luis 10, Carla 0.
    await tapText(tester, '4 partes iguales');
    await tapText(tester, 'Montos');
    await typeInto(tester, 0, '30');
    await typeInto(tester, 1, '20');
    await typeInto(tester, 2, '10');
    await typeInto(tester, 3, '');
    expect(find.text('La suma coincide'), findsOneWidget);
    await typeInto(tester, 2, '15');
    expect(find.text(r'Sobran $5.00'), findsOneWidget);
    await typeInto(tester, 2, '10');
    await tapText(tester, 'Listo');
    expect(find.text('Montos exactos'), findsOneWidget);
    await tapText(tester, 'Guardar gasto');

    final ledger = (await tester.runAsync(() => storage.ledger.load(groupId)))!;
    expect(ledger.balances.values.fold<int>(0, (a, b) => a + b), 0);
    final byName = {
      for (final m in ledger.members) m.name: ledger.balances[m.id],
    };
    // Dinner 68 (Tú paid, 17 each) + taxi 60 (Tú 40, Ana 20; 30/20/10/0).
    expect(byName, {
      'Tú': 6800 - 1700 + 4000 - 3000,
      'Ana': -1700 + 2000 - 2000,
      'Luis': -1700 - 1000,
      'Carla': -1700,
    });
    expect(ledger.expenseCount, 2);
  });

  testWidgets('editing an expense changes it instead of adding another', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    final groupId = await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage);
    await tapText(tester, 'Viaje a Cuenca');
    await tapText(tester, 'Cena en Olón');
    expect(find.text('Editar gasto'), findsOneWidget);
    await typeInto(tester, 0, '80');
    await tapText(tester, 'Guardar gasto');
    final list = (await tester.runAsync(() => storage.expenses.list(groupId)))!;
    expect(list, hasLength(1));
    expect(list.single.expense.amountMinor, 8000);
    expect(find.text(r'$80.00'), findsWidgets);
  });
}
