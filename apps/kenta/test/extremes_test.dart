import 'package:core_storage/core_storage.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:split_engine/split_engine.dart';

import 'harness.dart';

/// Extreme but possible data: the screens must not overflow or crash.
void main() {
  const longGroup =
      'Viaje de fin de año de toda la familia extendida a la costa norte';
  const longPerson = 'Maria de los Angeles Fernandez de la Torre Villacis';
  const longConcept =
      'Cena de despedida con todos los primos en el restaurante del puerto';

  Future<String> seedExtreme(WidgetTester tester, KentaStorage storage) async {
    return (await tester.runAsync(() async {
      final id = await storage.groups.createGroup(
        name: longGroup,
        icon: 'initial',
        baseCurrency: usd,
        myName: 'Tú',
        otherNames: [
          longPerson,
          for (var i = 1; i <= 12; i++) 'Persona número $i',
        ],
      );
      final members = await storage.groups.members(id);
      final b = (calculateExpense(
        amountMinor: 99999999999,
        currency: usd,
        baseCurrency: usd,
        payers: [PayerEntry(members[1].id, 99999999999)],
        splitType: SplitType.equal,
        entries: [for (final m in members) SplitEntry(m.id)],
      ) as Valid<ExpenseBreakdown>).value;
      await storage.expenses.save(
        ExpenseDraft(
          groupId: id,
          description: longConcept,
          currency: usd,
          date: DateTime.now(),
          breakdown: b,
        ),
      );
      return id;
    }))!;
  }

  for (final (name, size, scale) in [
    ('360x640 at 100%', const Size(360, 640), 1.0),
    ('320x568 at 130%', const Size(320, 568), 1.3),
  ]) {
    testWidgets('long names and a huge amount fit: $name', (tester) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await seedExtreme(tester, storage);
      await pumpKentaApp(tester, storage, size: size, textScale: scale);
      void ok(String what) {
        final e = tester.takeException();
        expect(
          e is FlutterError ? e.toStringDeep() : e,
          isNull,
          reason: 'layout of $what',
        );
      }

      ok('home');
      await tapText(tester, longGroup);
      ok('expenses');
      await tapText(tester, 'Saldos');
      ok('balances');
      await tapText(tester, 'Gastos');
      await tapText(tester, longConcept);
      ok('edit expense with 14 people and a huge amount');
      await tapText(tester, 'Pagó');
      ok('payers');
    });
  }

  testWidgets('typing the biggest amount fits the amount field', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await seedGroup(tester, storage);
    await pumpKentaApp(
      tester,
      storage,
      size: const Size(320, 568),
      textScale: 1.3,
    );
    await tapText(tester, 'Viaje a Cuenca');
    await tapText(tester, 'Añadir gasto');
    await typeInto(tester, 0, '999999999.99');
    expect(tester.takeException(), isNull);
  });
}
