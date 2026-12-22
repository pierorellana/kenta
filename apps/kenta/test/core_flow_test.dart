import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).hitTestable();
  await tester.ensureVisible(find.text(text).first);
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tap(finder.first);
  await settle(tester);
}

Future<void> typeInto(WidgetTester tester, int fieldIndex, String text) async {
  await tester.enterText(find.byType(EditableText).at(fieldIndex), text);
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  testWidgets(
    'a whole event, offline: group, expenses, balances, payments, undo',
    (tester) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await pumpKentaApp(tester, storage);

      // Welcome -> create the first group with two friends.
      await tapText(tester, 'Crear mi primer grupo');
      await typeInto(tester, 0, 'Viaje a Cuenca');
      await tapText(tester, 'Añadir persona');
      await typeInto(tester, 1, 'Ana');
      await tapText(tester, 'Añadir persona');
      await typeInto(tester, 2, 'Luis');
      await tapText(tester, 'Crear grupo');

      // Straight into the new group.
      expect(find.text('Viaje a Cuenca'), findsOneWidget);
      expect(find.text('Tú, Ana y Luis · USD'), findsOneWidget);
      expect(find.text('Aún no hay gastos'), findsOneWidget);

      // A common expense: amount + concept + save (payer and split preset).
      await tapText(tester, 'Añadir gasto');
      await typeInto(tester, 0, '90');
      await typeInto(tester, 1, 'Cena');
      await tapText(tester, 'Guardar gasto');
      expect(find.text('Cena'), findsOneWidget);
      expect(find.text(r'$90.00'), findsWidgets);
      expect(find.text('Pagaste tú · Hoy'), findsOneWidget);

      // Balances: "Tú" paid 90 for three -> they owe 60.
      await tapText(tester, 'Saldos');
      expect(find.text(r'Te deben $60.00'), findsOneWidget);
      expect(find.text('Faltan 2 pagos'), findsOneWidget);
      expect(find.text('Ana te paga a ti'), findsOneWidget);

      // Mark Ana's payment as done.
      await tester.tap(
        find.bySemanticsLabel(RegExp('Marcar como pagado: Ana')).first,
      );
      await settle(tester);
      expect(find.text('Falta 1 pago'), findsOneWidget);
      expect(find.text('PAGOS HECHOS'), findsOneWidget);

      // The ledger in the database still adds up to zero.
      final groupId = (await tester.runAsync(storage.groups.listSummaries))!
          .single
          .group
          .id;
      final ledger = (await tester.runAsync(
        () => storage.ledger.load(groupId),
      ))!;
      expect(ledger.balances.values.fold<int>(0, (a, b) => a + b), 0);
      expect(ledger.settlements, hasLength(1));

      // Delete the expense, then undo it.
      await tapText(tester, 'Gastos');
      await tapText(tester, 'Cena');
      expect(find.text('Editar gasto'), findsOneWidget);
      await tapText(tester, 'Borrar');
      await tapText(tester, 'Borrar'); // confirm
      expect(find.text('Gasto borrado'), findsOneWidget);
      expect(find.text('Aún no hay gastos'), findsOneWidget);
      await tapText(tester, 'Deshacer');
      expect(find.text('Cena'), findsOneWidget);
      expect(find.text('Gasto borrado'), findsNothing);
    },
  );
}
