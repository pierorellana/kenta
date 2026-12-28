import 'dart:convert';

import 'package:core_paywall/core_paywall.dart';
import 'package:core_storage/core_storage.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenta/src/services/platform_services.dart';

import 'harness.dart';

/// A real 1x1 PNG, so the image decoder is happy.
final List<int> png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

Future<void> openNewExpense(WidgetTester tester) async {
  await tapText(tester, 'Viaje a Cuenca');
  await tapText(tester, 'Añadir gasto');
  // The photo row lives in "Más opciones".
  await tapText(tester, 'Más opciones');
}

Future<ExpenseDetail> expenseNamed(
  WidgetTester tester,
  KentaStorage storage,
  String groupId,
  String name,
) async {
  final all = (await tester.runAsync(() => storage.expenses.list(groupId)))!;
  return all.firstWhere((e) => e.expense.description == name);
}

void main() {
  testWidgets('free: adding a photo opens the Paywall and nothing is asked '
      'from the camera', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    final services = TestServices();
    await pumpKentaApp(tester, storage, services: services);
    await openNewExpense(tester);

    expect(find.text('Añadir foto del recibo'), findsOneWidget);
    await tapText(tester, 'Añadir foto del recibo');
    expect(find.text('Kenta Pro'), findsOneWidget);
    expect(
      find.text(
        'Guardar fotos de recibos es una función Pro. Desbloquéala con un '
        'solo pago.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.bySemanticsLabel('Cerrar').first);
    await settle(tester);
    expect(services.camera.asked, isEmpty);
    expect(find.text('Foto del recibo'), findsNothing);
  });

  testWidgets('Pro: take a photo, save, and it is stored by relative path', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    final groupId = await seedGroup(tester, storage);
    final services = TestServices(store: FakeEntitlementService(pro: true));
    services.camera.next = (bytes: png, extension: 'png');
    await pumpKentaApp(tester, storage, services: services);
    await openNewExpense(tester);

    await tapText(tester, 'Añadir foto del recibo');
    expect(find.text('Tomar foto'), findsOneWidget);
    expect(find.text('Elegir de la galería'), findsOneWidget);
    await tapText(tester, 'Tomar foto');
    expect(services.camera.asked, [PhotoOrigin.camera]);
    expect(find.text('Foto del recibo'), findsOneWidget);

    await typeInto(tester, 0, '25');
    await typeInto(tester, 1, 'Taxi con recibo');
    await tapText(tester, 'Guardar gasto');

    // The expense is saved first and its photo right after: wait for it.
    var taxi = await expenseNamed(tester, storage, groupId, 'Taxi con recibo');
    for (var i = 0; i < 20 && taxi.expense.receiptPath == null; i++) {
      await settle(tester);
      taxi = await expenseNamed(tester, storage, groupId, 'Taxi con recibo');
    }
    final path = taxi.expense.receiptPath!;
    expect(path, 'receipts/${taxi.expense.id}.png');
    expect(await tester.runAsync(() => storage.receipts.read(path)), png);
  });

  testWidgets('choosing from the gallery uses the gallery', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    final services = TestServices(store: FakeEntitlementService(pro: true));
    services.camera.next = (bytes: png, extension: 'jpg');
    await pumpKentaApp(tester, storage, services: services);
    await openNewExpense(tester);
    await tapText(tester, 'Añadir foto del recibo');
    await tapText(tester, 'Elegir de la galería');
    expect(services.camera.asked, [PhotoOrigin.gallery]);
  });

  testWidgets('cancelling the camera leaves the form as it was', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    final services = TestServices(store: FakeEntitlementService(pro: true));
    await pumpKentaApp(tester, storage, services: services); // next == null
    await openNewExpense(tester);
    await tapText(tester, 'Añadir foto del recibo');
    await tapText(tester, 'Tomar foto');
    expect(find.text('Añadir foto del recibo'), findsOneWidget);
    expect(find.text('Foto del recibo'), findsNothing);
  });

  testWidgets('remove and replace a stored photo; the old file goes away', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    final groupId = await seedGroup(tester, storage);
    final services = TestServices(store: FakeEntitlementService(pro: true));
    await pumpKentaApp(tester, storage, services: services);

    // An expense that already has a photo.
    final seeded = await expenseNamed(tester, storage, groupId, 'Cena en Olón');
    final oldPath = (await tester.runAsync(() async {
      final path = await storage.receipts.save(
        seeded.expense.id,
        png,
        extension: 'png',
      );
      await storage.expenses.setReceiptPath(seeded.expense.id, path);
      return path;
    }))!;
    await settle(tester);

    await tapText(tester, 'Viaje a Cuenca');
    await tapText(tester, 'Cena en Olón');
    expect(find.text('Foto del recibo'), findsOneWidget);

    // Remove it, then add a different one (another extension).
    await tapText(tester, 'Quitar');
    expect(find.text('Añadir foto del recibo'), findsOneWidget);
    services.camera.next = (bytes: png, extension: 'jpg');
    await tapText(tester, 'Añadir foto del recibo');
    await tapText(tester, 'Elegir de la galería');
    await tapText(tester, 'Guardar gasto');

    final after = await expenseNamed(tester, storage, groupId, 'Cena en Olón');
    expect(after.expense.receiptPath, 'receipts/${seeded.expense.id}.jpg');
    expect(
      await tester.runAsync(() => storage.receipts.read(oldPath)),
      isNull,
      reason: 'the replaced photo is deleted',
    );
  });

  testWidgets('removing the photo clears the link and deletes the file', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    final groupId = await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage, services: TestServices());

    final seeded = await expenseNamed(tester, storage, groupId, 'Cena en Olón');
    final path = (await tester.runAsync(() async {
      final p = await storage.receipts.save(seeded.expense.id, png);
      await storage.expenses.setReceiptPath(seeded.expense.id, p);
      return p;
    }))!;
    await settle(tester);

    // Free plan: an existing photo can still be seen and removed.
    await tapText(tester, 'Viaje a Cuenca');
    await tapText(tester, 'Cena en Olón');
    expect(find.text('Foto del recibo'), findsOneWidget);
    await tapText(tester, 'Ver');
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Cerrar').first);
    await settle(tester);
    await tapText(tester, 'Quitar');
    await tapText(tester, 'Guardar gasto');

    final after = await expenseNamed(tester, storage, groupId, 'Cena en Olón');
    expect(after.expense.receiptPath, isNull);
    expect(await tester.runAsync(() => storage.receipts.read(path)), isNull);
  });

  testWidgets('the photo row fits a small phone at 130%', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    final services = TestServices(store: FakeEntitlementService(pro: true));
    services.camera.next = (bytes: png, extension: 'png');
    await pumpKentaApp(
      tester,
      storage,
      services: services,
      textScale: 1.3,
      size: const Size(320, 568),
    );
    await openNewExpense(tester);
    expect(tester.takeException(), isNull);
    await tapText(tester, 'Añadir foto del recibo');
    await tapText(tester, 'Tomar foto');
    expect(find.text('Foto del recibo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
