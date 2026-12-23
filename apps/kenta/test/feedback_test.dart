import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

/// Every action that changes data answers back, and the ones that can be
/// undone say how.
void main() {
  testWidgets('saving an expense confirms it and offers to undo', (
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
    expect(find.text('Gasto guardado en tu teléfono'), findsOneWidget);

    await tapText(tester, 'Deshacer');
    expect(find.text('Gasto guardado en tu teléfono'), findsNothing);
    final left = (await tester.runAsync(() => storage.expenses.list(groupId)))!;
    expect(left.map((e) => e.expense.description), isNot(contains('Café')));
  });

  testWidgets('editing an expense says the changes were saved, no undo', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage);
    await tapText(tester, 'Viaje a Cuenca');
    await tapText(tester, 'Cena en Olón');
    await typeInto(tester, 1, 'Cena en Montañita');
    await tapText(tester, 'Guardar gasto');
    expect(find.text('Cambios guardados'), findsOneWidget);
    expect(find.text('Deshacer'), findsNothing);
  });

  testWidgets('marking a payment confirms it and can be taken back', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    final groupId = await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage);
    await tapText(tester, 'Viaje a Cuenca');
    await tapText(tester, 'Saldos');
    await tester.tap(
      find.bySemanticsLabel(RegExp('Marcar como pagado: Ana')).first,
    );
    await settle(tester);
    expect(find.text('Pago marcado como hecho'), findsOneWidget);

    await tapText(tester, 'Deshacer');
    final ledger = (await tester.runAsync(() => storage.ledger.load(groupId)))!;
    expect(ledger.settlements, isEmpty);
  });

  testWidgets('who owes you gets a reminder with how to pay you', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    final share = FakeSharer();
    await pumpKentaApp(tester, storage, services: TestServices(share: share));
    await tapText(tester, 'Viaje a Cuenca');
    await tapText(tester, 'Saldos');

    // Only the payments owed to me carry the button.
    expect(find.bySemanticsLabel('Recordar a Ana'), findsOneWidget);
    expect(find.bySemanticsLabel('Recordar a Tú'), findsNothing);
    final box = tester
        .getSemantics(find.bySemanticsLabel('Recordar a Ana'))
        .rect;
    expect(box.width, greaterThanOrEqualTo(44));
    expect(box.height, greaterThanOrEqualTo(44));
    await tester.tap(find.bySemanticsLabel('Recordar a Ana'));
    await settle(tester);
    expect(share.texts, hasLength(1));
    expect(share.texts.single, contains('Ana'));
    expect(share.texts.single, contains(r'$17.00'));
    expect(share.texts.single, contains('Viaje a Cuenca'));
  });
}
