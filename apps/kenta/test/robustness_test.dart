import 'package:core_paywall/core_paywall.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kenta/src/screens/create_group_screen.dart';
import 'package:kenta/src/screens/group_screen.dart';

import 'package:split_engine/split_engine.dart' show usd;

import 'harness.dart';

void main() {
  group('closing a form with something typed in it', () {
    testWidgets('Nuevo gasto asks, and "Seguir editando" keeps everything', (
      tester,
    ) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await seedGroup(tester, storage);
      await pumpKentaApp(tester, storage);
      await tapText(tester, 'Viaje a Cuenca');
      await tapText(tester, 'Añadir gasto');
      await typeInto(tester, 0, '12');
      await tapText(tester, 'Cancelar');
      expect(find.text('¿Descartar lo que escribiste?'), findsOneWidget);
      await tapText(tester, 'Seguir editando');
      expect(find.text('Nuevo gasto'), findsOneWidget);
      expect(find.text('12'), findsWidgets);
      await tapText(tester, 'Cancelar');
      await tapText(tester, 'Descartar');
      expect(find.text('Nuevo gasto'), findsNothing);
      expect(find.bySemanticsLabel('Añadir gasto'), findsOneWidget);
    });

    testWidgets('an empty form closes without asking', (tester) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await seedGroup(tester, storage);
      await pumpKentaApp(tester, storage);
      await tapText(tester, 'Viaje a Cuenca');
      await tapText(tester, 'Añadir gasto');
      await tapText(tester, 'Cancelar');
      expect(find.text('¿Descartar lo que escribiste?'), findsNothing);
      expect(find.text('Nuevo gasto'), findsNothing);
    });

    testWidgets('saving does not ask', (tester) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await seedGroup(tester, storage);
      await pumpKentaApp(tester, storage);
      await tapText(tester, 'Viaje a Cuenca');
      await tapText(tester, 'Añadir gasto');
      await typeInto(tester, 0, '30');
      await typeInto(tester, 1, 'Taxi');
      await tapText(tester, 'Guardar gasto');
      expect(find.text('¿Descartar lo que escribiste?'), findsNothing);
      expect(find.text('Taxi'), findsOneWidget);
    });

    testWidgets('editing an expense never asks', (tester) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await seedGroup(tester, storage);
      await pumpKentaApp(tester, storage);
      await tapText(tester, 'Viaje a Cuenca');
      await tapText(tester, 'Cena en Olón');
      await typeInto(tester, 1, 'Cena en Olón 2');
      await tapText(tester, 'Cancelar');
      expect(find.text('¿Descartar lo que escribiste?'), findsNothing);
    });

    testWidgets('Nuevo grupo asks when a name or a person was typed', (
      tester,
    ) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await pumpKentaApp(tester, storage);
      await tapText(tester, 'Crear mi primer grupo');
      await tapText(tester, 'Cancelar');
      expect(find.text('¿Descartar lo que escribiste?'), findsNothing);

      await tapText(tester, 'Crear mi primer grupo');
      await tapText(tester, 'Añadir persona');
      await typeInto(tester, 1, 'Ana');
      await tapText(tester, 'Cancelar');
      expect(find.text('¿Descartar lo que escribiste?'), findsOneWidget);
      await tapText(tester, 'Descartar');
      expect(find.text('Crear grupo'), findsNothing);
    });
  });

  group('taps', () {
    testWidgets('a double tap on a group opens it once', (tester) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await seedGroup(tester, storage);
      await pumpKentaApp(tester, storage);
      final row = find.text('Viaje a Cuenca').hitTestable().first;
      final at = tester.getCenter(row);
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tapAt(at);
      await settle(tester);
      expect(find.byType(GroupScreen, skipOffstage: false), findsOneWidget);
    });

    testWidgets('a double tap on "Nuevo grupo" opens one form', (tester) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await seedGroup(tester, storage);
      await pumpKentaApp(tester, storage);
      final at = tester.getCenter(find.text('Nuevo grupo').first);
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 30));
      await tester.tapAt(at);
      await settle(tester);
      expect(
        find.byType(CreateGroupScreen, skipOffstage: false),
        findsOneWidget,
      );
    });

    testWidgets('a double tap on "Guardar gasto" saves one expense', (
      tester,
    ) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      final id = await seedGroup(tester, storage);
      await pumpKentaApp(tester, storage);
      await tapText(tester, 'Viaje a Cuenca');
      await tapText(tester, 'Añadir gasto');
      await typeInto(tester, 0, '10');
      await typeInto(tester, 1, 'Café');
      final at = tester.getCenter(find.text('Guardar gasto').first);
      await tester.tapAt(at);
      await tester.tapAt(at);
      await settle(tester);
      final list = (await tester.runAsync(() => storage.expenses.list(id)))!;
      expect(list.where((e) => e.expense.description == 'Café'), hasLength(1));
    });
  });

  group('people', () {
    testWidgets('names that differ only by case or spaces are refused', (
      tester,
    ) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await pumpKentaApp(tester, storage);
      await tapText(tester, 'Crear mi primer grupo');
      await typeInto(tester, 0, 'Viaje');
      await tapText(tester, 'Añadir persona');
      await typeInto(tester, 1, 'Ana');
      await tapText(tester, 'Añadir persona');
      await typeInto(tester, 2, '  ana ');
      await tapText(tester, 'Crear grupo');
      expect(find.text('Hay dos personas con el mismo nombre'), findsOneWidget);
    });

    testWidgets('a person called like me ("Tú") is refused', (tester) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await pumpKentaApp(tester, storage);
      await tapText(tester, 'Crear mi primer grupo');
      await typeInto(tester, 0, 'Viaje');
      await tapText(tester, 'Añadir persona');
      await typeInto(tester, 1, 'tú');
      await tapText(tester, 'Crear grupo');
      expect(find.text('Hay dos personas con el mismo nombre'), findsOneWidget);
    });

    testWidgets('a group with only me works end to end', (tester) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await pumpKentaApp(tester, storage);
      await tapText(tester, 'Crear mi primer grupo');
      await typeInto(tester, 0, 'Mis gastos');
      await tapText(tester, 'Crear grupo');
      await tapText(tester, 'Añadir gasto');
      await typeInto(tester, 0, '15');
      await typeInto(tester, 1, 'Almuerzo');
      await tapText(tester, 'Guardar gasto');
      expect(find.text('Almuerzo'), findsOneWidget);
      await tapText(tester, 'Saldos');
      expect(find.text('Nadie le debe a nadie.'), findsOneWidget);
      expect(find.text('Estás al día'), findsOneWidget);
    });
  });

  group('amounts', () {
    testWidgets('zero, a lone separator and spaces do not save', (
      tester,
    ) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await seedGroup(tester, storage);
      await pumpKentaApp(tester, storage);
      await tapText(tester, 'Viaje a Cuenca');
      await tapText(tester, 'Añadir gasto');
      await typeInto(tester, 1, 'Algo');
      for (final text in ['0', '0.00', '.', ',', '0,0']) {
        await typeInto(tester, 0, text);
        final button = tester.widget<Semantics>(
          find
              .ancestor(
                of: find.text('Guardar gasto'),
                matching: find.byType(Semantics),
              )
              .first,
        );
        expect(button.properties.enabled, isFalse, reason: 'amount "$text"');
      }
      // Letters never get in.
      await typeInto(tester, 0, '12abc');
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText).first)
            .controller
            .text,
        isNot(contains('a')),
      );
    });

    testWidgets('a comma works as the decimal separator', (tester) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      final id = await seedGroup(tester, storage);
      await pumpKentaApp(tester, storage);
      await tapText(tester, 'Viaje a Cuenca');
      await tapText(tester, 'Añadir gasto');
      await typeInto(tester, 0, '12,5');
      await typeInto(tester, 1, 'Jugo');
      await tapText(tester, 'Guardar gasto');
      final list = (await tester.runAsync(() => storage.expenses.list(id)))!;
      expect(
        list
            .firstWhere((e) => e.expense.description == 'Jugo')
            .expense
            .amountMinor,
        1250,
      );
    });
  });

  group('currency', () {
    testWidgets('changing the currency forgets the old rate', (tester) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await seedGroup(tester, storage);
      await pumpKentaApp(
        tester,
        storage,
        services: TestServices(store: FakeEntitlementService(pro: true)),
      );
      await tapText(tester, 'Viaje a Cuenca');
      await tapText(tester, 'Añadir gasto');
      await tapText(tester, 'Más opciones');
      await tapText(tester, 'Moneda');
      await tapText(tester, 'Euro');
      // fields: amount, concept, rate
      await typeInto(tester, 2, '1.1');
      await tapText(tester, 'Moneda');
      await tapText(tester, 'Libra esterlina');
      final rate = tester.widget<EditableText>(find.byType(EditableText).at(2));
      expect(rate.controller.text, isEmpty);
    });
  });

  group('payers', () {
    testWidgets('going back to one payer clears the amounts in the boxes', (
      tester,
    ) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await seedGroup(tester, storage);
      await pumpKentaApp(tester, storage);
      await tapText(tester, 'Viaje a Cuenca');
      await tapText(tester, 'Añadir gasto');
      await typeInto(tester, 0, '100');
      await tapText(tester, 'Pagó');
      await tester.tap(find.byType(KentaSwitch));
      await settle(tester);
      await tapText(tester, 'Ana');
      // Two boxes now (Tú and Ana): type what Ana put in.
      await typeInto(tester, 0, '40');
      expect(find.text('40'), findsOneWidget);
      // Untick Ana (the ring): only one payer is left, the boxes go away;
      // tick her again.
      Future<void> ring() async {
        await tester.tap(find.byType(CheckRing).at(1));
        await settle(tester);
      }

      await ring();
      await ring();
      final boxes = find.byType(EditableText);
      for (var i = 0; i < boxes.evaluate().length; i++) {
        expect(
          tester.widget<EditableText>(boxes.at(i)).controller.text,
          isEmpty,
          reason: 'box $i shows a forgotten amount',
        );
      }
    });
  });

  group('sharing odd groups', () {
    Future<void> share(WidgetTester tester, TestServices services) async {
      await tapText(tester, 'Saldos');
      await tapText(tester, 'Compartir resumen');
      await tapText(tester, 'Compartir como texto');
      await tapText(tester, 'Compartir como imagen');
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await settle(tester);
      await tapText(tester, 'Compartir como PDF');
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)),
      );
      await settle(tester);
    }

    testWidgets('a group with no expenses at all', (tester) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await tester.runAsync(
        () => storage.groups.createGroup(
          name: 'Vacío',
          icon: 'initial',
          baseCurrency: usd,
          myName: 'Tú',
          otherNames: ['Ana'],
        ),
      );
      final services = TestServices(store: FakeEntitlementService(pro: true));
      await pumpKentaApp(tester, storage, services: services);
      await tapText(tester, 'Vacío');
      await share(tester, services);
      expect(tester.takeException(), isNull);
      expect(services.share.texts, hasLength(1));
      expect(services.share.files, hasLength(2));
    });

    testWidgets('a group where everything is already settled', (tester) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await seedGroup(tester, storage);
      await pumpKentaApp(tester, storage);
      await tapText(tester, 'Viaje a Cuenca');
      await tapText(tester, 'Saldos');
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byType(CheckRing).first);
        await settle(tester);
      }
      expect(find.text('Nadie le debe a nadie.'), findsOneWidget);
      final services = TestServices(store: FakeEntitlementService(pro: true));
      await pumpKentaApp(tester, storage, services: services);
      await tapText(tester, 'Viaje a Cuenca');
      await share(tester, services);
      expect(tester.takeException(), isNull);
    });
  });
}
