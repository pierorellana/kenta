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

void main() {
  testWidgets('with two groups the counter says "2 de 2 gratis" and the '
      'third one opens the Paywall', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await makeGroups(tester, storage, 2);
    final services = TestServices();
    await pumpKentaApp(tester, storage, services: services);

    expect(find.text('2 de 2 gratis'), findsOneWidget);
    await tapText(tester, 'Nuevo grupo');

    expect(find.text('Kenta Pro'), findsOneWidget);
    expect(
      find.text(
        'Ya usaste tus 2 grupos gratis. Desbloquea los que quieras con un '
        'solo pago.',
      ),
      findsOneWidget,
    );
    expect(find.text(r'$3.99'), findsOneWidget);
    expect(find.text(r'Desbloquear por $3.99'), findsOneWidget);
    expect(find.text('Restaurar compra'), findsOneWidget);
    expect(
      find.text('Pago único. Tus grupos actuales nunca se bloquean.'),
      findsOneWidget,
    );

    // Closing it creates nothing and locks nothing: both groups still open.
    await tester.tap(find.bySemanticsLabel('Cerrar').first);
    await settle(tester);
    expect(find.text('Kenta Pro'), findsNothing);
    expect(find.text('Nombre'), findsNothing);
    await tapText(tester, 'Grupo 1');
    expect(find.text('Aún no hay gastos'), findsOneWidget);
    expect(services.store.purchaseCalls, 0);
  });

  testWidgets('buying unlocks Pro and goes on to create the group', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await makeGroups(tester, storage, 2);
    final services = TestServices();
    await pumpKentaApp(tester, storage, services: services);

    await tapText(tester, 'Nuevo grupo');
    await tapText(tester, r'Desbloquear por $3.99');

    expect(services.store.isPro, isTrue);
    expect(services.store.purchaseCalls, 1);
    expect(find.text('Kenta Pro'), findsNothing);
    expect(find.text('¡Listo! Kenta Pro está desbloqueado.'), findsOneWidget);
    // Straight on to the create-group form.
    expect(find.text('Crear grupo'), findsOneWidget);
  });

  testWidgets('Pro users have no limit and no paywall', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await makeGroups(tester, storage, 3);
    final services = TestServices(store: FakeEntitlementService(pro: true));
    await pumpKentaApp(tester, storage, services: services);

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
    await pumpKentaApp(
      tester,
      storage,
      services: TestServices(store: FakeEntitlementService(price: null)),
    );
    await tapText(tester, 'Nuevo grupo');
    expect(find.text('Desbloquear Kenta Pro'), findsOneWidget);
    expect(find.textContaining(r'$'), findsNothing);
  });

  testWidgets('archiving frees a free slot; reopening at the limit asks for '
      'Pro', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await makeGroups(tester, storage, 2);
    final fake = FakeEntitlementService();
    await pumpKentaApp(tester, storage, services: TestServices(store: fake));

    // Archive "Grupo 1" from its menu.
    await tapText(tester, 'Grupo 1');
    await tester.tap(find.bySemanticsLabel('Más opciones').first);
    await settle(tester);
    await tapText(tester, 'Archivar grupo');
    await tapText(tester, 'Archivar grupo'); // the confirmation button
    expect(find.text('Grupo archivado'), findsOneWidget);
    expect(find.text('1 de 2 gratis'), findsOneWidget);
    expect(find.text('ARCHIVADOS'), findsOneWidget);

    // A third group is now allowed without paying (only one is active).
    await tapText(tester, 'Nuevo grupo');
    expect(find.text('Kenta Pro'), findsNothing);
    expect(find.text('Crear grupo'), findsOneWidget);
    await tapText(tester, 'Cancelar');
    await makeGroups(tester, storage, 1, prefix: 'Extra'); // two active again
    await settle(tester);

    // Reopening the archived one would be a third active group.
    await tapText(tester, 'Grupo 1');
    await tester.tap(find.bySemanticsLabel('Más opciones').first);
    await settle(tester);
    await tapText(tester, 'Reabrir grupo');
    expect(find.text('Kenta Pro'), findsOneWidget);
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
      await pumpKentaApp(
        tester,
        storage,
        locale: locale,
        themeMode: theme,
        textScale: scale,
        size: size,
        services: TestServices(),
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
