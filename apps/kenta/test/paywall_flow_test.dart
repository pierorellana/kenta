import 'package:core_paywall/core_paywall.dart';
import 'package:core_storage/core_storage.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:split_engine/split_engine.dart' show usd;

import 'harness.dart';

/// Creates [count] extra groups straight in the database.
Future<void> makeGroups(
  WidgetTester tester,
  KentaStorage storage,
  int count, {
  String prefix = 'Grupo',
}) async {
  await tester.runAsync(() async {
    for (var i = 1; i <= count; i++) {
      await storage.groups.createGroup(
        name: '$prefix $i',
        icon: 'initial',
        baseCurrency: usd,
        myName: 'Tú',
        otherNames: ['Ana'],
      );
    }
  });
}

/// Ends the trial: it started 31 days ago.
void expire(FakeEntitlementService store) {
  final now = DateTime.now().toUtc();
  store.setTrial(start: now.subtract(const Duration(days: 31)), now: now);
}

void main() {
  testWidgets('during the trial there is no group limit and no Paywall', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await makeGroups(tester, storage, 3);
    final services = TestServices();
    await pumpKentaApp(tester, storage, services: services);

    expect(
      find.text('Prueba de 30 días: empieza con tu primer gasto'),
      findsOneWidget,
    );
    await tapText(tester, 'Nuevo grupo');
    expect(find.text('Kenta Pro'), findsNothing);
    expect(find.text('Crear grupo'), findsOneWidget);
  });

  testWidgets('the counter says how many days of trial are left', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await makeGroups(tester, storage, 1);
    final fake = FakeEntitlementService();
    final now = DateTime.now().toUtc();
    fake.setTrial(start: now.subtract(const Duration(days: 4)), now: now);
    await pumpKentaApp(tester, storage, services: TestServices(store: fake));

    expect(find.text('Prueba: quedan 26 días'), findsOneWidget);
  });

  testWidgets('with the trial over, a new group opens the Paywall and the '
      'groups that exist still open', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await makeGroups(tester, storage, 2);
    final fake = FakeEntitlementService();
    expire(fake);
    await pumpKentaApp(tester, storage, services: TestServices(store: fake));

    expect(find.text('Prueba terminada · solo lectura'), findsOneWidget);
    await tapText(tester, 'Nuevo grupo');

    expect(find.text('Kenta Pro'), findsOneWidget);
    expect(
      find.text(
        'Tu prueba de 30 días terminó. Tus datos siguen aquí: desbloquea '
        'Kenta con un solo pago para seguir agregando gastos.',
      ),
      findsOneWidget,
    );
    expect(find.text(r'$3.99'), findsOneWidget);
    expect(find.text(r'Desbloquear por $3.99'), findsOneWidget);
    expect(find.text('Restaurar compra'), findsOneWidget);
    expect(
      find.text('Pago único. Tus datos nunca se bloquean.'),
      findsOneWidget,
    );

    // Closing it creates nothing and locks nothing: groups still open.
    await tester.tap(find.bySemanticsLabel('Cerrar').first);
    await settle(tester);
    expect(find.text('Kenta Pro'), findsNothing);
    expect(find.text('Nombre'), findsNothing);
    await tapText(tester, 'Grupo 1');
    expect(find.text('Aún no hay gastos'), findsOneWidget);
    expect(fake.purchaseCalls, 0);
  });

  testWidgets('buying unlocks Pro and goes on to create the group', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await makeGroups(tester, storage, 2);
    final fake = FakeEntitlementService();
    expire(fake);
    await pumpKentaApp(tester, storage, services: TestServices(store: fake));

    await tapText(tester, 'Nuevo grupo');
    await tapText(tester, r'Desbloquear por $3.99');

    expect(fake.isPro, isTrue);
    expect(fake.purchaseCalls, 1);
    expect(find.text('Kenta Pro'), findsNothing);
    expect(find.text('¡Listo! Kenta Pro está desbloqueado.'), findsOneWidget);
    // Straight on to the create-group form.
    expect(find.text('Crear grupo'), findsOneWidget);
  });

  testWidgets('Pro users have no trial counter and no paywall', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await makeGroups(tester, storage, 3);
    final fake = FakeEntitlementService(pro: true);
    expire(fake); // the purchase wins over an old trial
    await pumpKentaApp(tester, storage, services: TestServices(store: fake));

    expect(find.text('Pro'), findsOneWidget);
    await tapText(tester, 'Nuevo grupo');
    expect(find.text('Kenta Pro'), findsNothing);
    expect(find.text('Crear grupo'), findsOneWidget);
  });

  testWidgets('a cancelled or failed purchase keeps the Paywall and says why', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await makeGroups(tester, storage, 2);
    final fake = FakeEntitlementService(
      nextPurchase: PurchaseOutcome.cancelled,
    );
    expire(fake);
    await pumpKentaApp(tester, storage, services: TestServices(store: fake));

    await tapText(tester, 'Nuevo grupo');
    await tapText(tester, r'Desbloquear por $3.99');
    expect(find.text('Kenta Pro'), findsOneWidget);
    expect(find.textContaining('No se pudo'), findsNothing);

    fake.nextPurchase = PurchaseOutcome.storeUnavailable;
    await tapText(tester, r'Desbloquear por $3.99');
    expect(
      find.text(
        'No se pudo conectar con la tienda. Revisa tu conexión e inténtalo de '
        'nuevo.',
      ),
      findsOneWidget,
    );
    expect(fake.isPro, isFalse);
  });

  testWidgets('restore purchase unlocks, or says nothing was found', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await makeGroups(tester, storage, 2);
    final fake = FakeEntitlementService();
    expire(fake);
    await pumpKentaApp(tester, storage, services: TestServices(store: fake));

    await tapText(tester, 'Nuevo grupo');
    await tapText(tester, 'Restaurar compra');
    expect(
      find.text(
        'No encontramos compras anteriores en esta cuenta de la tienda.',
      ),
      findsOneWidget,
    );

    fake.nextRestore = PurchaseOutcome.unlocked;
    await tapText(tester, 'Restaurar compra');
    expect(fake.isPro, isTrue);
    expect(find.text('Kenta Pro'), findsNothing);
    expect(fake.restoreCalls, 2);
  });

  testWidgets('without a price from the store the button does not invent one', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await makeGroups(tester, storage, 2);
    final fake = FakeEntitlementService(price: null);
    expire(fake);
    await pumpKentaApp(tester, storage, services: TestServices(store: fake));
    await tapText(tester, 'Nuevo grupo');
    expect(find.text('Desbloquear Kenta'), findsOneWidget);
    expect(find.textContaining(r'$'), findsNothing);
  });

  testWidgets('with the trial over a group is read-only: no add button, no '
      'people editing, an unlock button instead', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await makeGroups(tester, storage, 1);
    final fake = FakeEntitlementService();
    expire(fake);
    await pumpKentaApp(tester, storage, services: TestServices(store: fake));

    await tapText(tester, 'Grupo 1');
    expect(find.bySemanticsLabel('Añadir gasto'), findsNothing);
    expect(
      find.textContaining('Tu prueba terminó: solo lectura'),
      findsOneWidget,
    );
    expect(find.text('Desbloquear Kenta'), findsOneWidget);

    await tapText(tester, 'Personas');
    expect(find.text('Agregar persona'), findsNothing);
    expect(find.text('Archivar grupo'), findsNothing);

    // Sharing the summary is still possible: the data is the person's.
    await tapText(tester, 'Saldos');
    expect(find.text('Compartir resumen'), findsOneWidget);

    // Buying while the group is open lifts the lock on the spot.
    await tapText(tester, 'Gastos');
    await tapText(tester, 'Desbloquear Kenta');
    await tapText(tester, r'Desbloquear por $3.99');
    expect(find.text('Desbloquear Kenta'), findsNothing);
    expect(find.bySemanticsLabel('Añadir gasto'), findsWidgets);
  });

  testWidgets('an archived group reopens during the trial, but not after', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await makeGroups(tester, storage, 1);
    final fake = FakeEntitlementService();
    await pumpKentaApp(tester, storage, services: TestServices(store: fake));

    await tapText(tester, 'Grupo 1');
    await tapText(tester, 'Personas');
    await tapText(tester, 'Archivar grupo');
    await tapText(tester, 'Archivar grupo'); // the confirmation button
    expect(find.text('Grupo archivado'), findsOneWidget);
    expect(find.text('ARCHIVADOS'), findsOneWidget);

    await tapText(tester, 'Grupo 1');
    expect(find.text('Reabrir grupo'), findsOneWidget);

    expire(fake);
    await settle(tester);
    expect(find.text('Reabrir grupo'), findsNothing);
    expect(find.text('Desbloquear Kenta'), findsOneWidget);
  });

  for (final (name, locale, theme, scale, size) in [
    (
      'es dark 130% small phone',
      const Locale('es'),
      'dark',
      1.3,
      const Size(320, 568),
    ),
    (
      'en light 130% small phone',
      const Locale('en'),
      'light',
      1.3,
      const Size(320, 568),
    ),
    ('en light 100%', const Locale('en'), 'light', 1.0, const Size(390, 844)),
  ]) {
    testWidgets('the Paywall fits without overflow: $name', (tester) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await makeGroups(tester, storage, 2);
      final fake = FakeEntitlementService();
      expire(fake);
      await pumpKentaApp(
        tester,
        storage,
        locale: locale,
        themeMode: theme,
        textScale: scale,
        size: size,
        services: TestServices(store: fake),
      );
      await tapText(
        tester,
        locale.languageCode == 'es' ? 'Nuevo grupo' : 'New group',
      );
      expect(find.text('Kenta Pro'), findsOneWidget);
      expect(tester.takeException(), isNull);
      // The unlock button and "Restore" stay reachable.
      expect(find.textContaining(r'$3.99'), findsWidgets);
    });
  }
}
