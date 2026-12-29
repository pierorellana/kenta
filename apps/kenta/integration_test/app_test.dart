// End-to-end tests that run on a real phone (or simulator):
//
//   fvm flutter test integration_test -d <device id>      (in apps/kenta)
//
// They drive the real screens, with the real fonts and a real SQLite file in
// the phone's temporary folder, and check the numbers against sums done here
// by hand. Only the system services (share sheet, camera, store) are fakes:
// a native sheet would stop the test.
import 'dart:io';

import 'package:core_paywall/core_paywall.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kenta/src/app.dart';
import 'package:kenta/src/services/kenta_services.dart';
import 'package:kenta/src/services/platform_services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:split_engine/split_engine.dart';

class _Sharer implements Sharer {
  final texts = <String>[];
  final files = <String>[];

  @override
  Future<void> shareText(String text, {Rect? origin}) async => texts.add(text);

  @override
  Future<void> shareFile(
    List<int> bytes, {
    required String name,
    required String mimeType,
    String? text,
    Rect? origin,
  }) async => files.add('$name:${bytes.length}');
}

class _Picker implements BackupPicker {
  List<int>? next;
  @override
  Future<List<int>?> pickBackup() async => next;
}

class _Photos implements PhotoSource {
  @override
  Future<({List<int> bytes, String extension})?> pick(PhotoOrigin o) async =>
      null;
}

class _Phone {
  _Phone(this.dir, this.storage);

  final Directory dir;
  KentaStorage storage;
  final sharer = _Sharer();
  final picker = _Picker();
  final store = FakeEntitlementService();

  static Future<_Phone> fresh() async {
    final tmp = await getTemporaryDirectory();
    final dir = await tmp.createTemp('kenta_e2e_');
    final phone = _Phone(dir, await _open(dir));
    await phone.storage.settings.set('language', 'es');
    await phone.storage.settings.set('theme_mode', 'light');
    return phone;
  }

  static Future<KentaStorage> _open(Directory dir) async => KentaStorage(
    executor: openKentaDatabaseFile(File('${dir.path}/kenta.sqlite')),
    documentsDirectory: dir,
  );

  /// Closes the database and opens the same file again, like killing the app.
  Future<void> restart() async {
    await storage.database.close();
    storage = await _open(dir);
  }

  Future<void> dispose() async {
    await storage.database.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }
}

Future<void> _launch(WidgetTester tester, _Phone p) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    KentaApp(
      storage: p.storage,
      services: KentaServices(
        entitlement: p.store,
        sharer: p.sharer,
        backups: p.picker,
        photos: _Photos(),
      ),
      showGallery: false,
      splashMinimum: const Duration(milliseconds: 200),
    ),
  );
  await _settle(tester);
}

/// Real time passes (the database and the animations are real).
Future<void> _settle(WidgetTester tester, [int ms = 600]) async {
  for (var waited = 0; waited < ms; waited += 100) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tap(WidgetTester tester, String text) async {
  var finder = find.text(text);
  if (finder.evaluate().isEmpty) finder = find.bySemanticsLabel(text);
  expect(finder, findsWidgets, reason: 'nothing to tap called "$text"');
  // The one on top (a dialog's button, not the form under it).
  final onTop = finder.hitTestable();
  await tester.ensureVisible(finder.first);
  await tester.pump(const Duration(milliseconds: 100));
  await tester.tap(onTop.evaluate().isNotEmpty ? onTop.first : finder.first);
  await _settle(tester);
}

Future<void> _type(WidgetTester tester, int field, String text) async {
  await tester.enterText(find.byType(EditableText).at(field), text);
  await tester.pump(const Duration(milliseconds: 100));
}

void _see(String text, {int count = 1}) =>
    expect(find.text(text), count == 0 ? findsNothing : findsNWidgets(count));

Future<GroupLedger> _ledger(_Phone p) async {
  final id = (await p.storage.groups.listSummaries()).first.group.id;
  return (await p.storage.ledger.load(id))!;
}

Future<void> _runApp(
  WidgetTester tester,
  Future<void> Function(_Phone) body,
) async {
  final phone = await _Phone.fresh();
  try {
    await _launch(tester, phone);
    await body(phone);
  } finally {
    await tester.pumpWidget(const SizedBox());
    await phone.dispose();
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('first run: welcome, first group, first expenses, balances', (
    tester,
  ) async {
    await _runApp(tester, (phone) async {
      // A first run starts on Welcome (the splash goes first).
      _see('Crear mi primer grupo');
      await _tap(tester, 'Crear mi primer grupo');
      await _type(tester, 0, 'Viaje a Cuenca');
      await _tap(tester, 'Añadir persona');
      await _type(tester, 1, 'Ana');
      await _tap(tester, 'Añadir persona');
      await _type(tester, 2, 'Luis');
      await _tap(tester, 'Añadir persona');
      await _type(tester, 3, 'Carla');
      await _tap(tester, 'Crear grupo');
      _see('Viaje a Cuenca');
      _see('Aún no hay gastos');

      // $90.00 paid by me, split equally between four: 22.50 each.
      await _tap(tester, 'Añadir gasto');
      await _type(tester, 0, '90');
      await _type(tester, 1, 'Cena');
      _see(r'4 partes iguales · $22.50 c/u');
      await _tap(tester, 'Guardar gasto');
      _see('Gasto guardado en tu teléfono');
      _see('Cena');

      var ledger = await _ledger(phone);
      final me = ledger.me!.id;
      final byName = {for (final m in ledger.members) m.name: m.id};
      expect(ledger.balances[me], 6750);
      for (final other in ['Ana', 'Luis', 'Carla']) {
        expect(ledger.balances[byName[other]], -2250, reason: other);
      }

      // $40.01 among three (Tú, Ana, Luis): 13.34, 13.34, 13.33 (the cent
      // goes to whoever comes first), paid by Tú.
      await _tap(tester, 'Añadir gasto');
      await _type(tester, 0, '40.01');
      await _type(tester, 1, 'Taxi');
      await _tap(tester, 'Dividir entre');
      await _tap(tester, 'Carla'); // leaves Carla out
      await _tap(tester, 'Listo');
      await _tap(tester, 'Guardar gasto');
      ledger = await _ledger(phone);
      final total = ledger.balances.values.fold<int>(0, (a, b) => a + b);
      expect(total, 0, reason: 'balances always add up to zero');
      expect(ledger.balances[byName['Carla']], -2250);
      expect(ledger.balances[byName['Ana']], -2250 - 1334);
      expect(ledger.balances[byName['Luis']], -2250 - 1333);
      expect(ledger.balances[me], 6750 + 4001 - 1334);

      // Balances tab: everything adds up on screen too.
      await _tap(tester, 'Saldos');
      _see('Faltan 3 pagos');
      expect(find.textContaining('Te deben'), findsWidgets);
    });
  });

  testWidgets('edit, delete, undo, mark paid, remind and share', (
    tester,
  ) async {
    await _runApp(tester, (phone) async {
      final id = await phone.storage.groups.createGroup(
        name: 'Casa',
        icon: 'initial',
        baseCurrency: usd,
        myName: 'Tú',
        otherNames: ['Ana'],
      );
      final members = await phone.storage.groups.members(id);
      final b = (calculateExpense(
        amountMinor: 5000,
        currency: usd,
        baseCurrency: usd,
        payers: [PayerEntry(members.first.id, 5000)],
        splitType: SplitType.equal,
        entries: [for (final m in members) SplitEntry(m.id)],
      ) as Valid<ExpenseBreakdown>).value;
      await phone.storage.expenses.save(
        ExpenseDraft(
          groupId: id,
          description: 'Luz',
          currency: usd,
          date: DateTime.now(),
          breakdown: b,
        ),
      );
      await phone.restart();
      await _launch(tester, phone);

      // Home shows the group; open it and see the expense.
      _see('Casa');
      await _tap(tester, 'Casa');
      _see('Luz');

      // Edit: amount 60 -> Ana owes 30.
      await _tap(tester, 'Luz');
      await _type(tester, 0, '60');
      await _tap(tester, 'Guardar gasto');
      _see('Cambios guardados');
      expect((await _ledger(phone)).balances[members.last.id], -3000);

      // Delete and undo.
      await _tap(tester, 'Luz');
      await _tap(tester, 'Borrar');
      await _tap(tester, 'Borrar');
      _see('Gasto borrado');
      _see('Aún no hay gastos');
      await _tap(tester, 'Deshacer');
      _see('Luz');

      // Balances: remind Ana, mark it paid, undo, mark again.
      await _tap(tester, 'Saldos');
      await _tap(tester, 'Recordar a Ana');
      expect(phone.sharer.texts, hasLength(1));
      expect(phone.sharer.texts.single, contains(r'$30.00'));
      await tester.tap(
        find.bySemanticsLabel(RegExp('Marcar como pagado: Ana')).first,
      );
      await _settle(tester);
      _see('Pago marcado como hecho');
      await _tap(tester, 'Deshacer');
      expect((await _ledger(phone)).settlements, isEmpty);
      await tester.tap(
        find.bySemanticsLabel(RegExp('Marcar como pagado: Ana')).first,
      );
      await _settle(tester);
      expect((await _ledger(phone)).settlements, hasLength(1));
      _see('PAGOS HECHOS');

      // Share summary as text.
      await _tap(tester, 'Compartir resumen');
      await _tap(tester, 'Compartir como texto');
      expect(phone.sharer.texts, hasLength(2));
      expect(phone.sharer.texts.last, contains('Casa'));
      await _tap(tester, 'Listo');
    });
  });

  testWidgets('archive, trial end, paywall, restart keeps everything', (
    tester,
  ) async {
    await _runApp(tester, (phone) async {
      for (final name in ['Uno', 'Dos']) {
        await phone.storage.groups.createGroup(
          name: name,
          icon: 'initial',
          baseCurrency: usd,
          myName: 'Tú',
          otherNames: ['Ana'],
        );
      }
      await phone.restart();
      await _launch(tester, phone);

      // During the trial there is no group limit: the third one just opens.
      await _tap(tester, 'Nuevo grupo');
      await _type(tester, 0, 'Tres');
      await _tap(tester, 'Crear grupo');
      expect(await phone.storage.groups.listSummaries(), hasLength(3));
      await _tap(tester, 'Grupos');

      // Archive one and reopen it: allowed while the trial runs.
      await _tap(tester, 'Uno');
      await _tap(tester, 'Personas');
      await _tap(tester, 'Archivar grupo');
      await _tap(tester, 'Archivar grupo');

      // The trial ends: everything stays readable, a new group asks to unlock.
      final now = DateTime.now().toUtc();
      phone.store.setTrial(
        start: now.subtract(const Duration(days: 31)),
        now: now,
      );
      await _settle(tester);
      await _tap(tester, 'Nuevo grupo');
      _see(r'Desbloquear por $3.99'); // the Paywall, with the store's price
      await _tap(tester, 'Cerrar');
      await _tap(tester, 'Dos');
      _see('Desbloquear Kenta');
      await tester.pageBack();
      await _settle(tester);

      // Kill the app and open it again: nothing is lost.
      await phone.restart();
      await _launch(tester, phone);
      for (final name in ['Dos', 'Tres']) {
        _see(name);
      }
    });
  });

  testWidgets('settings: language, theme and a backup round trip', (
    tester,
  ) async {
    await _runApp(tester, (phone) async {
      await phone.storage.groups.createGroup(
        name: 'Respaldo',
        icon: 'initial',
        baseCurrency: usd,
        myName: 'Tú',
        otherNames: ['Ana'],
      );
      await phone.restart();
      await _launch(tester, phone);

      await _tap(tester, 'Ajustes');
      await _tap(tester, 'English');
      _see('Settings');
      await _tap(tester, 'Español');
      _see('Ajustes');
      await _tap(tester, 'Oscuro');
      await _settle(tester, 1200);
      await _tap(tester, 'Claro');
      await _settle(tester, 1200);

      // Export: a .kenta file goes to the share sheet.
      await _tap(tester, 'Exportar respaldo');
      expect(phone.sharer.files, hasLength(1));
      expect(phone.sharer.files.single, startsWith('kenta-'));

      // Restore into a database that already has the same data: nothing new.
      final bytes = await phone.storage.backup.exportBytes();
      phone.picker.next = bytes;
      await _tap(tester, 'Restaurar respaldo');
      await _tap(tester, 'Restaurar');
      _see('Ese respaldo no traía nada nuevo.');
      await _tap(tester, 'Listo');
    });
  });

  testWidgets('another currency (Pro) is converted once, rounded once', (
    tester,
  ) async {
    await _runApp(tester, (phone) async {
      phone.store.pro = true;
      await phone.storage.groups.createGroup(
        name: 'Europa',
        icon: 'initial',
        baseCurrency: usd,
        myName: 'Tú',
        otherNames: ['Ana'],
      );
      await phone.restart();
      await _launch(tester, phone);
      await _tap(tester, 'Europa');
      await _tap(tester, 'Añadir gasto');
      await _type(tester, 0, '100');
      await _type(tester, 1, 'Hotel');
      await _tap(tester, 'Más opciones');
      await _tap(tester, 'Moneda');
      await _tap(tester, 'Euro');
      await _type(tester, 2, '1.0855');
      await _tap(tester, 'Guardar gasto');
      final ledger = await _ledger(phone);
      // 100.00 EUR x 1.0855 = 108.55 USD, paid by me, split in two: my share
      // is 54.28 (the odd cent goes to whoever comes first) and Ana's 54.27.
      expect(ledger.balances[ledger.me!.id], 10855 - 5428);
      final ana = ledger.members.firstWhere((m) => m.name == 'Ana');
      expect(ledger.balances[ana.id], -5427);
      expect(ledger.balances.values.fold<int>(0, (a, b) => a + b), 0);
    });
  });

  testWidgets('several payers, and exact, percent and shares splits', (
    tester,
  ) async {
    await _runApp(tester, (phone) async {
      await phone.storage.groups.createGroup(
        name: 'Cuatro',
        icon: 'initial',
        baseCurrency: usd,
        myName: 'Tú',
        otherNames: ['Ana', 'Luis', 'Carla'],
      );
      await phone.restart();
      await _launch(tester, phone);
      await _tap(tester, 'Cuatro');

      // $60 paid 40 by me and 20 by Ana, split exactly 30 / 20 / 10 / 0.
      await _tap(tester, 'Añadir gasto');
      await _type(tester, 0, '60');
      await _type(tester, 1, 'Taxi');
      await _tap(tester, 'Pagó');
      await tester.tap(find.byType(KentaSwitch));
      await _settle(tester);
      await _tap(tester, 'Ana');
      await _type(tester, 0, '40');
      _see(r'Faltan $20.00');
      await _type(tester, 1, '20');
      _see('La suma coincide');
      await _tap(tester, 'Listo');
      await _tap(tester, 'Dividir entre');
      await _tap(tester, 'Montos');
      await _type(tester, 0, '30');
      await _type(tester, 1, '20');
      await _type(tester, 2, '10');
      await _type(tester, 3, '');
      _see('La suma coincide');
      await _type(tester, 2, '15');
      _see(r'Sobran $5.00');
      await _type(tester, 2, '10');
      await _tap(tester, 'Listo');
      await _tap(tester, 'Guardar gasto');

      // $80 by me, split by percent 50 / 30 / 20 / 0: 40 / 24 / 16 / 0.
      await _tap(tester, 'Añadir gasto');
      await _type(tester, 0, '80');
      await _type(tester, 1, 'Cena');
      await _tap(tester, 'Dividir entre');
      await _tap(tester, '%');
      await _type(tester, 0, '50');
      await _type(tester, 1, '30');
      await _type(tester, 2, '20');
      await _type(tester, 3, '');
      await _tap(tester, 'Listo');
      await _tap(tester, 'Guardar gasto');

      // $10 by Luis, shares 2 : 1 : 1 : 0 -> 5.00 / 2.50 / 2.50 / 0.
      await _tap(tester, 'Añadir gasto');
      await _type(tester, 0, '10');
      await _type(tester, 1, 'Café');
      await _tap(tester, 'Pagó');
      await _tap(tester, 'Luis');
      await _tap(tester, 'Listo');
      await _tap(tester, 'Dividir entre');
      await _tap(tester, 'Partes');
      await _type(tester, 0, '2');
      await _type(tester, 1, '1');
      await _type(tester, 2, '1');
      await _type(tester, 3, '');
      await _tap(tester, 'Listo');
      await _tap(tester, 'Guardar gasto');

      final ledger = await _ledger(phone);
      final by = {
        for (final m in ledger.members) m.name: ledger.balances[m.id],
      };
      expect(by, {
        'Tú': 4000 - 3000 + 8000 - 4000 - 500,
        'Ana': 2000 - 2000 - 2400 - 250,
        'Luis': -1000 - 1600 + 1000 - 250,
        'Carla': 0,
      });
      expect(by.values.fold<int>(0, (a, b) => a + (b ?? 0)), 0);
      expect(ledger.expenseCount, 3);
    });
  });

  testWidgets('500 expenses: the group opens fast and scrolls', (tester) async {
    await _runApp(tester, (phone) async {
      final id = await phone.storage.groups.createGroup(
        name: 'Grande',
        icon: 'initial',
        baseCurrency: usd,
        myName: 'Tú',
        otherNames: ['Ana', 'Luis', 'Carla', 'Marta'],
      );
      final members = await phone.storage.groups.members(id);
      for (var i = 0; i < 500; i++) {
        final amount = 100 + (i * 37) % 9000;
        final b = (calculateExpense(
          amountMinor: amount,
          currency: usd,
          baseCurrency: usd,
          payers: [PayerEntry(members[i % members.length].id, amount)],
          splitType: SplitType.equal,
          entries: [for (final m in members) SplitEntry(m.id)],
        ) as Valid<ExpenseBreakdown>).value;
        await phone.storage.expenses.save(
          ExpenseDraft(
            groupId: id,
            description: 'Gasto $i',
            currency: usd,
            date: DateTime.now().subtract(Duration(hours: i)),
            breakdown: b,
          ),
        );
      }
      await phone.restart();
      await _launch(tester, phone);
      final clock = Stopwatch()..start();
      await _tap(tester, 'Grande');
      clock.stop();
      // ignore: avoid_print
      print(
        'PERF open group with 500 expenses: ${clock.elapsedMilliseconds} ms '
        '(includes ~600 ms of waiting)',
      );
      expect(clock.elapsedMilliseconds, lessThan(6000));
      await tester.fling(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -3000),
        3000,
      );
      await _settle(tester, 1500);
      expect(tester.takeException(), isNull);
      await _tap(tester, 'Saldos');
      final ledger = await _ledger(phone);
      expect(ledger.balances.values.fold<int>(0, (a, b) => a + b), 0);
    });
  });
}
