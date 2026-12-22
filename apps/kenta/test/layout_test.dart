import 'package:core_paywall/core_paywall.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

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
    required this.more,
    required this.share,
    required this.people,
    required this.settings,
    required this.currencyRow,
    required this.currency,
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
  final String more;
  final String share;
  final String people;
  final String settings;
  final String currencyRow;
  final String currency;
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
  more: 'Más opciones',
  share: 'Compartir resumen',
  people: 'Personas y datos de pago',
  settings: 'Ajustes',
  currencyRow: 'Moneda por defecto',
  currency: 'Moneda',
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
  more: 'More options',
  share: 'Share summary',
  people: 'People and payment details',
  settings: 'Settings',
  currencyRow: 'Default currency',
  currency: 'Currency',
);

/// Walks every screen of the core flow and fails on any layout exception
/// (overflow, unbounded sizes).
Future<void> walkEverything(WidgetTester tester, Words w) async {
  void ok(String what) {
    final error = tester.takeException();
    expect(
      error is FlutterError ? error.toStringDeep() : error,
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

/// The share summary, people and person-editor screens.
Future<void> walkShareAndPeople(WidgetTester tester, Words w) async {
  void ok(String what) {
    final error = tester.takeException();
    expect(
      error is FlutterError ? error.toStringDeep() : error,
      isNull,
      reason: 'layout of $what',
    );
  }

  await tapText(tester, 'Viaje a Cuenca');
  await tester.tap(find.bySemanticsLabel(w.more).first);
  await settle(tester);
  ok('group menu');
  await tapText(tester, w.share);
  ok('share summary');
  await tester.tap(find.bySemanticsLabel(RegExp('Viaje a Cuenca')).first);
  await settle(tester);
  await tester.tap(find.bySemanticsLabel(w.more).first);
  await settle(tester);
  await tapText(tester, w.people);
  ok('people');
  await tapText(tester, w.addPerson);
  ok('person editor');
}

/// Ajustes, scrolled to the bottom, and its currency sheet.
Future<void> walkSettings(WidgetTester tester, Words w) async {
  void ok(String what) {
    final error = tester.takeException();
    expect(error, isNull, reason: 'layout of $what');
  }

  await tester.tap(find.bySemanticsLabel(w.settings).first);
  await settle(tester);
  ok('settings');
  await tester.drag(
    find.byType(SingleChildScrollView).first,
    const Offset(0, -2000),
  );
  await settle(tester);
  ok('settings / bottom');
  await tester.drag(
    find.byType(SingleChildScrollView).first,
    const Offset(0, 2000),
  );
  await settle(tester);
  await tapText(tester, w.currencyRow);
  ok('currency sheet');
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

    testWidgets('share and people fit: $name', (tester) async {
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
      await walkShareAndPeople(tester, words);
    });

    testWidgets('an expense in another currency fits: $name', (tester) async {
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
        services: TestServices(store: FakeEntitlementService(pro: true)),
      );
      await tapText(tester, 'Viaje a Cuenca');
      await tapText(tester, words.add);
      await tapText(tester, words.currency);
      expect(tester.takeException(), isNull, reason: 'currency sheet');
      await tapText(tester, 'Euro');
      await typeInto(tester, 0, '100');
      await typeInto(tester, 2, '1.0855');
      expect(tester.takeException(), isNull, reason: 'rate row');
    });

    testWidgets('settings fit: $name', (tester) async {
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
      await walkSettings(tester, words);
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
