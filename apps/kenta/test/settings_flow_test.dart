import 'dart:io';

import 'package:core_paywall/core_paywall.dart';
import 'package:core_storage/core_storage.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenta/src/version.dart';

import 'harness.dart';

/// Home -> Ajustes.
Future<void> openSettings(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('Ajustes').first);
  await settle(tester);
  expect(find.text('IDIOMA'), findsOneWidget);
}

Future<void> markWelcomeSeen(WidgetTester tester, KentaStorage storage) =>
    tester.runAsync(() => storage.settings.set('welcome_seen', 'true'))
        as Future<void>;

void main() {
  test('the version in Ajustes is the one in pubspec.yaml', () {
    final line = File('pubspec.yaml')
        .readAsLinesSync()
        .firstWhere((l) => l.startsWith('version:'));
    expect(line.split(':').last.trim().split('+').first, kAppVersion);
  });

  testWidgets('language and appearance apply at once and are remembered', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage);
    await openSettings(tester);

    await tapText(tester, 'English');
    expect(find.text('LANGUAGE'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(await tester.runAsync(() => storage.settings.get('language')), 'en');

    await tapText(tester, 'Dark');
    expect(
      await tester.runAsync(() => storage.settings.get('theme_mode')),
      'dark',
    );

    // Back to the system language: nothing is stored.
    await tapText(tester, 'System'); // language control (first "System")
    expect(
      await tester.runAsync(() => storage.settings.get('language')),
      isNull,
    );
  });

  testWidgets('the default currency is chosen from the list', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage);
    await openSettings(tester);
    expect(find.textContaining('USD · '), findsOneWidget);
    await tapText(tester, 'Moneda por defecto');
    await tapText(tester, 'Euro');
    expect(find.textContaining('EUR · '), findsOneWidget);
    expect(
      await tester.runAsync(() => storage.settings.get('default_currency')),
      'EUR',
    );
  });

  testWidgets('exporting a backup shares a .kenta file and remembers when', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    final services = TestServices();
    await pumpKentaApp(tester, storage, services: services);
    await openSettings(tester);
    expect(find.text('Aún no has hecho un respaldo'), findsOneWidget);

    await tapText(tester, 'Exportar respaldo');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await settle(tester);

    final file = services.share.files.single;
    expect(file.name, matches(RegExp(r'^kenta-\d{4}-\d{2}-\d{2}\.kenta$')));
    expect(file.bytes.sublist(0, 2), 'PK'.codeUnits); // a zip
    expect(find.text('Último respaldo: hoy'), findsOneWidget);
  });

  testWidgets('export is free, also for people on the free plan', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    final services = TestServices(); // free
    await pumpKentaApp(tester, storage, services: services);
    await openSettings(tester);
    await tapText(tester, 'Exportar respaldo');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await settle(tester);
    expect(find.text('Kenta Pro'), findsNothing);
    expect(services.share.files, hasLength(1));
  });

  testWidgets('restoring a backup merges it and says what came in', (
    tester,
  ) async {
    // A phone with a group, and its backup.
    final other = memoryStorage();
    await seedGroup(tester, other);
    final backup = (await tester.runAsync(other.backup.exportBytes))!;
    await tester.runAsync(other.database.close);

    // A new phone, with nothing.
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await markWelcomeSeen(tester, storage);
    final services = TestServices();
    services.picker.next = backup;
    await pumpKentaApp(tester, storage, services: services);
    expect(find.text('Viaje a Cuenca'), findsNothing);
    await openSettings(tester);

    await tapText(tester, 'Restaurar respaldo');
    expect(find.text('¿Restaurar un respaldo?'), findsOneWidget);
    await tapText(tester, 'Restaurar');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await settle(tester);
    expect(
      find.text('Listo. 1 grupo y 1 gasto añadidos o actualizados.'),
      findsOneWidget,
    );

    // The group is there; restoring the same file again changes nothing.
    final groups = await tester.runAsync(() => storage.groups.listSummaries());
    expect(groups!.single.group.name, 'Viaje a Cuenca');
    await tapText(tester, 'Restaurar respaldo');
    await tapText(tester, 'Restaurar');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await settle(tester);
    expect(find.text('Ese respaldo no traía nada nuevo.'), findsOneWidget);
  });

  testWidgets('a file that is not a backup is refused and nothing changes', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await markWelcomeSeen(tester, storage);
    final services = TestServices();
    services.picker.next = [1, 2, 3, 4];
    await pumpKentaApp(tester, storage, services: services);
    await openSettings(tester);
    await tapText(tester, 'Restaurar respaldo');
    await tapText(tester, 'Restaurar');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await settle(tester);
    expect(
      find.text('Ese archivo no es un respaldo de Kenta válido.'),
      findsOneWidget,
    );
    expect(
      await tester.runAsync(() => storage.groups.listSummaries()),
      isEmpty,
    );
  });

  testWidgets('cancelling the file picker does nothing', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await markWelcomeSeen(tester, storage);
    final services = TestServices(); // picker.next is null
    await pumpKentaApp(tester, storage, services: services);
    await openSettings(tester);
    await tapText(tester, 'Restaurar respaldo');
    await tapText(tester, 'Restaurar');
    await settle(tester);
    expect(find.textContaining('Listo.'), findsNothing);
    expect(find.textContaining('respaldo válido'), findsNothing);
  });

  testWidgets('Pro: unlock from Ajustes, or restore the purchase', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    final fake = FakeEntitlementService();
    await pumpKentaApp(tester, storage, services: TestServices(store: fake));
    await openSettings(tester);

    // Free: "Restaurar compra" with nothing to restore says so.
    await tapText(tester, 'Restaurar compra');
    expect(
      find.text(
        'No encontramos compras anteriores en esta cuenta de la tienda.',
      ),
      findsOneWidget,
    );

    // The unlock row opens the Paywall with the general reason.
    await tapText(tester, 'Desbloquear Kenta Pro');
    expect(
      find.text('Desbloquea todo Kenta con un solo pago.'),
      findsOneWidget,
    );
    await tester.tap(find.bySemanticsLabel('Cerrar').first);
    await settle(tester);

    // Restoring finds it.
    fake.nextRestore = PurchaseOutcome.unlocked;
    await tapText(tester, 'Restaurar compra');
    expect(fake.isPro, isTrue);
    expect(find.text('Desbloqueado para siempre'), findsOneWidget);
    expect(find.text('Restaurar compra'), findsNothing);
  });
}
