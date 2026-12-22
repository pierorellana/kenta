import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).first);
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tap(find.text(text).hitTestable().first);
  await settle(tester);
}

class Words {
  const Words({
    required this.balances,
    required this.expenses,
    required this.add,
    required this.payer,
    required this.done,
    required this.equalSummary,
    required this.splitTabs,
    required this.newGroup,
    required this.addPerson,
    required this.cancel,
  });

  final String balances;
  final String expenses;
  final String add;
  final String payer;
  final String done;
  final String equalSummary;
  final List<String> splitTabs;
  final String newGroup;
  final String addPerson;
  final String cancel;
}

const _es = Words(
  balances: 'Saldos',
  expenses: 'Gastos',
  add: 'Añadir gasto',
  payer: 'Pagó',
  done: 'Listo',
  equalSummary: '4 partes iguales',
  splitTabs: ['Montos', '%', 'Partes'],
  newGroup: 'Nuevo grupo',
  addPerson: 'Añadir persona',
  cancel: 'Cancelar',
);

const _en = Words(
  balances: 'Balances',
  expenses: 'Expenses',
  add: 'Add expense',
  payer: 'Paid by',
  done: 'Done',
  equalSummary: '4 equal shares',
  splitTabs: ['Amounts', '%', 'Shares'],
  newGroup: 'New group',
  addPerson: 'Add person',
  cancel: 'Cancel',
);

/// Walks every screen of the core flow and fails on any layout exception
/// (overflow, unbounded sizes).
Future<void> walkEverything(WidgetTester tester, Words w) async {
  void ok(String what) {
    final error = tester.takeException();
    expect(
      error is FlutterError
          ? error.diagnostics.map((d) => d.toStringDeep()).join('\n')
          : error,
      isNull,
      reason: 'layout of $what',
    );
  }

  ok('home');
  expect(find.text('Viaje a Cuenca'), findsOneWidget);
  await tapText(tester, w.newGroup);
  ok('new group');
  await tapText(tester, w.addPerson);
  ok('new group with a person row');
  await tapText(tester, w.cancel);

  await tapText(tester, 'Viaje a Cuenca');
  ok('group / expenses');
  await tapText(tester, w.balances);
  ok('group / balances');
  await tapText(tester, w.expenses);
  await tapText(tester, w.add);
  ok('new expense');
  await tapText(tester, w.payer);
  ok('payers');
  await tester.tap(find.byType(KentaSwitch));
  await settle(tester);
  await tapText(tester, 'Ana');
  ok('payers / several');
  await tapText(tester, w.done);
  await tapText(tester, w.equalSummary);
  ok('split / equal');
  for (final tab in w.splitTabs) {
    await tapText(tester, tab);
    ok('split / $tab');
  }
}

void main() {
  final variants = <(String, Words, Locale, String, double, Size, bool)>[
    (
      'es, light, 100%',
      _es,
      const Locale('es'),
      'light',
      1.0,
      const Size(390, 844),
      false,
    ),
    (
      'es, dark, 130%, small phone',
      _es,
      const Locale('es'),
      'dark',
      1.3,
      const Size(320, 568),
      false,
    ),
    (
      'en, light, 130%, reduce motion',
      _en,
      const Locale('en'),
      'light',
      1.3,
      const Size(360, 640),
      true,
    ),
  ];
  for (final (name, words, locale, theme, scale, size, reduce) in variants) {
    testWidgets('every screen fits: $name', (tester) async {
      final storage = memoryStorage();
      addTearDown(() => tester.runAsync(storage.database.close));
      await seedGroup(tester, storage);
      await pumpKentaApp(
        tester,
        storage,
        locale: locale,
        themeMode: theme,
        textScale: scale,
        size: size,
        reduceMotion: reduce,
      );
      await walkEverything(tester, words);
    });
  }

  testWidgets('first launch: Welcome and the empty Home fit a small phone', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    await pumpKentaApp(
      tester,
      storage,
      textScale: 1.3,
      size: const Size(320, 568),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Crear mi primer grupo'), findsOneWidget);
  });
}
