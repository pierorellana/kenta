import 'dart:convert';

import 'package:core_paywall/core_paywall.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

/// Opens the group and goes to its "Saldos" tab, where sharing lives.
Future<void> openGroupMenu(WidgetTester tester) async {
  await tapText(tester, 'Viaje a Cuenca');
  await tapText(tester, 'Saldos');
}

void main() {
  testWidgets('the Saldos tab has its own "Compartir resumen" button', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage);
    await tapText(tester, 'Viaje a Cuenca');
    expect(find.text('Compartir resumen'), findsNothing);
    await tapText(tester, 'Saldos');
    await tapText(tester, 'Compartir resumen');
    expect(
      find.bySemanticsLabel(RegExp('Vista previa del resumen')),
      findsOneWidget,
    );
  });

  testWidgets('share as text: names, amounts and the free watermark', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    final services = TestServices();
    await pumpKentaApp(tester, storage, services: services);

    await openGroupMenu(tester);
    await tapText(tester, 'Compartir resumen');
    expect(
      find.bySemanticsLabel(RegExp('Vista previa del resumen')),
      findsOneWidget,
    );
    expect(find.text('Hecho con Kenta'), findsOneWidget); // in the preview

    await tapText(tester, 'Compartir como texto');
    final text = services.share.texts.single;
    expect(text, contains('Viaje a Cuenca'));
    expect(text, contains(r'Total: $68.00 · 4 personas'));
    expect(text, contains(r'• Ana → Tú: $17.00'));
    expect(text, contains(r'Tú: +$51.00'));
    expect(text, endsWith('Hecho con Kenta'));
  });

  testWidgets('Pro shares without the watermark', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    final services = TestServices(store: FakeEntitlementService(pro: true));
    await pumpKentaApp(tester, storage, services: services);

    await openGroupMenu(tester);
    await tapText(tester, 'Compartir resumen');
    expect(find.text('Hecho con Kenta'), findsNothing);
    expect(find.text('Quitar “Hecho con Kenta” con Pro'), findsNothing);
    await tapText(tester, 'Compartir como texto');
    expect(services.share.texts.single, isNot(contains('Hecho con Kenta')));
  });

  testWidgets('share as image sends a PNG', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    final services = TestServices();
    await pumpKentaApp(tester, storage, services: services);

    await openGroupMenu(tester);
    await tapText(tester, 'Compartir resumen');
    await tapText(tester, 'Compartir como imagen');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await settle(tester);

    final file = services.share.files.single;
    expect(file.name, 'kenta-viaje-a-cuenca.png');
    expect(file.mimeType, 'image/png');
    expect(file.bytes.sublist(1, 4), 'PNG'.codeUnits);
  });

  testWidgets('during the trial the PDF goes out right away', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    final services = TestServices();
    await pumpKentaApp(tester, storage, services: services);

    await openGroupMenu(tester);
    await tapText(tester, 'Compartir resumen');
    await tapText(tester, 'Compartir como PDF');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await settle(tester);

    expect(find.text('Kenta Pro'), findsNothing);
    final file = services.share.files.single;
    expect(file.mimeType, 'application/pdf');
    expect(utf8.decode(file.bytes.sublist(0, 4)), '%PDF');
  });

  testWidgets('with the trial over the PDF asks to unlock first, then shares '
      'it', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    final fake = FakeEntitlementService();
    final now = DateTime.now().toUtc();
    fake.setTrial(start: now.subtract(const Duration(days: 40)), now: now);
    final services = TestServices(store: fake);
    await pumpKentaApp(tester, storage, services: services);

    // Reading and sharing the group stay possible after the trial.
    await openGroupMenu(tester);
    await tapText(tester, 'Compartir resumen');
    await tapText(tester, 'Compartir como PDF');

    expect(find.text('Kenta Pro'), findsOneWidget);
    expect(find.textContaining('Tu prueba de 30 días terminó'), findsOneWidget);
    expect(services.share.files, isEmpty);

    // Unlock: the PDF goes out right away.
    await tapText(tester, r'Desbloquear por $3.99');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await settle(tester);
    final file = services.share.files.single;
    expect(file.mimeType, 'application/pdf');
    expect(file.name, 'kenta-viaje-a-cuenca.pdf');
  });

  testWidgets('removing the watermark is a Pro feature too', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage, services: TestServices());
    await openGroupMenu(tester);
    await tapText(tester, 'Compartir resumen');
    await tapText(tester, 'Quitar “Hecho con Kenta” con Pro');
    expect(find.text('Kenta Pro'), findsOneWidget);
    expect(find.textContaining('Quitar la marca'), findsOneWidget);
  });

  testWidgets('payment details and a real name reach the summary', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    final services = TestServices();
    await pumpKentaApp(tester, storage, services: services);

    // People and payment details: rename "Tú" and add how to pay.
    await tapText(tester, 'Viaje a Cuenca');
    await tapText(tester, 'Personas');
    expect(find.text('Sin dato de pago'), findsNWidgets(4));
    await tapText(tester, 'Tú');
    await typeInto(tester, 0, 'Piero');
    await typeInto(tester, 1, 'Banco Pichincha 2200123');
    await tapText(tester, 'Guardar');
    expect(find.text('Piero'), findsOneWidget);
    expect(find.text('Banco Pichincha 2200123'), findsOneWidget);

    // And a new person.
    await tapText(tester, 'Añadir persona');
    await typeInto(tester, 0, 'Marta');
    await tapText(tester, 'Guardar');
    expect(find.text('Marta'), findsOneWidget);

    // A taken name is refused with a reason.
    await tapText(tester, 'Añadir persona');
    await typeInto(tester, 0, 'ana');
    await tapText(tester, 'Guardar');
    expect(
      find.text('Ya hay alguien con ese nombre en el grupo'),
      findsOneWidget,
    );
    await tapText(tester, 'Cancelar');
    // Something was typed, so closing asks first.
    await tapText(tester, 'Descartar');

    // Share from Saldos.
    await tapText(tester, 'Saldos');
    await tapText(tester, 'Compartir resumen');
    await tapText(tester, 'Compartir como texto');
    final text = services.share.texts.single;
    // Said once, even though three people pay Piero.
    expect(
      'Datos de pago de Piero: Banco Pichincha 2200123'.allMatches(text),
      hasLength(1),
    );
    expect(text, contains(r'Piero: +$51.00'));
    expect(text, contains('Total: \$68.00 · 5 personas'));
    expect(text, isNot(contains('Tú')));
  });

  testWidgets('the "you appear as Tú" hint leads to People', (tester) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    await pumpKentaApp(tester, storage, services: TestServices());
    await openGroupMenu(tester);
    await tapText(tester, 'Compartir resumen');
    expect(find.textContaining('Apareces como “Tú”'), findsOneWidget);
    await tapText(tester, 'Cambiar nombre');
    expect(find.text('Editar persona'), findsOneWidget);
  });
}
