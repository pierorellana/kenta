import 'package:core_paywall/core_paywall.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void main() {
  testWidgets('trial: the Currency row opens the list straight away', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage, services: TestServices());

    await tapText(tester, 'Viaje a Cuenca');
    await tapText(tester, 'Añadir gasto');
    await tapText(tester, 'Más opciones');
    // No "Pro" badge during the trial.
    expect(find.text('USD · Dólar estadounidense'), findsOneWidget);
    await tapText(tester, 'Moneda');
    expect(find.text('Kenta Pro'), findsNothing);
    expect(find.text('Euro'), findsOneWidget);
  });

  testWidgets('Pro: an expense in euros with a rate, converted once', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    final groupId = await seedGroup(tester, storage);
    final services = TestServices(store: FakeEntitlementService(pro: true));
    await pumpKentaApp(tester, storage, services: services);

    await tapText(tester, 'Viaje a Cuenca');
    await tapText(tester, 'Añadir gasto');
    await tapText(tester, 'Más opciones');
    await tapText(tester, 'Moneda');
    await tapText(tester, 'Euro');
    expect(find.text('1 EUR equivale a'), findsOneWidget);
    // The amount field now speaks euros.
    expect(find.text('€'), findsOneWidget);

    // Amount and concept, but no rate yet: it says what is missing.
    await typeInto(tester, 0, '100');
    await typeInto(tester, 1, 'Hotel');
    expect(find.text('Escribe la tasa de cambio'), findsWidgets);

    await typeInto(tester, 2, '1.085');
    expect(find.text(r'Se registra como $108.50'), findsOneWidget);
    // The share of each person is shown in the group currency.
    await tapText(tester, 'Dividir entre');
    expect(
      find.text(r'$27.13'),
      findsWidgets,
    ); // 10850 / 4 = 2712.5 -> 2713/2712
    await tapText(tester, 'Listo');
    await tapText(tester, 'Guardar gasto');

    // The list shows what was paid (euros); the totals are in dollars.
    expect(find.text('€100.00'), findsOneWidget);
    expect(find.text(r'$176.50'), findsOneWidget);

    final saved = (await tester.runAsync(
      () => storage.expenses.list(groupId),
    ))!;
    final hotel = saved.firstWhere((e) => e.expense.description == 'Hotel');
    expect(hotel.expense.currency, 'EUR');
    expect(hotel.expense.amountMinor, 10000);
    expect(hotel.expense.rateToBase, 1085000);
    expect(hotel.expense.amountBaseMinor, 10850);
    expect(
      hotel.shares.fold<int>(0, (a, s) => a + s.shareMinor),
      10850,
      reason: 'shares add up to the converted amount',
    );

    // Editing brings the currency and the rate back.
    await tapText(tester, 'Hotel');
    expect(find.text('USD · Dólar estadounidense'), findsNothing);
    expect(find.text('EUR · Euro'), findsOneWidget);
    expect(find.text('1 EUR equivale a'), findsOneWidget);
  });

  testWidgets('the balances of a group stay in its own currency', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    final services = TestServices(store: FakeEntitlementService(pro: true));
    await pumpKentaApp(tester, storage, services: services);
    await tapText(tester, 'Viaje a Cuenca');
    await tapText(tester, 'Añadir gasto');
    await tapText(tester, 'Más opciones');
    await tapText(tester, 'Moneda');
    await tapText(tester, 'Euro');
    await typeInto(tester, 0, '100');
    await typeInto(tester, 1, 'Hotel');
    await typeInto(tester, 2, '1.1');
    await tapText(tester, 'Guardar gasto');
    await tapText(tester, 'Saldos');
    // "Tú" paid 68 + 110 and owes a quarter of 178.
    expect(find.text(r'Te deben $133.50'), findsOneWidget);
  });

  testWidgets('Pro: the picker lists every currency and the search finds one', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    final services = TestServices(store: FakeEntitlementService(pro: true));
    await pumpKentaApp(tester, storage, services: services);

    await tapText(tester, 'Viaje a Cuenca');
    await tapText(tester, 'Añadir gasto');
    await tapText(tester, 'Más opciones');
    await tapText(tester, 'Moneda');
    // The search field is the first (and only) editable text in the sheet.
    await tester.enterText(find.byType(EditableText).last, 'kuwait');
    await settle(tester);
    expect(find.text('Dinar kuwaití'), findsOneWidget);
    expect(find.text('Euro'), findsNothing);
    await tester.enterText(find.byType(EditableText).last, 'zzzz');
    await settle(tester);
    expect(find.text('No hay monedas con ese nombre'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).last, 'yen');
    await settle(tester);
    await tapText(tester, 'Yen japonés');
    expect(find.text('1 JPY equivale a'), findsOneWidget);
  });
}
