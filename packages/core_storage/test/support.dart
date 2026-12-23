import 'dart:io';
import 'dart:math';

import 'package:core_storage/core_storage.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:split_engine/split_engine.dart';
import 'package:test/test.dart';

/// A clock the test moves by hand.
class FakeClock {
  FakeClock([DateTime? start]) : now = start ?? DateTime.utc(2026, 12, 22, 12);

  DateTime now;

  DateTime call() => now;

  void advance([Duration by = const Duration(minutes: 1)]) => now = now.add(by);
}

/// One storage on an in-memory database and a temporary documents folder.
class TestEnv {
  TestEnv._(this.storage, this.clock, this.documents);

  factory TestEnv({int seed = 1, FakeClock? clock}) {
    // Tests open several independent in-memory databases on purpose.
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final fakeClock = clock ?? FakeClock();
    // Its own private parent, so tests can look at the parent folder without
    // seeing other tests' (or other programs') temporary files.
    final root = Directory.systemTemp.createTempSync('kenta_test_');
    final documents = Directory('${root.path}/documents')..createSync();
    final storage = KentaStorage(
      executor: NativeDatabase.memory(),
      documentsDirectory: documents,
      clock: fakeClock.call,
      ids: IdGenerator(Random(seed)),
    );
    addTearDown(() async {
      await storage.close();
      if (root.existsSync()) root.deleteSync(recursive: true);
    });
    return TestEnv._(storage, fakeClock, documents);
  }

  final KentaStorage storage;
  final FakeClock clock;
  final Directory documents;

  KentaDatabase get db => storage.database;

  /// Creates a group in USD with "Tú" + [others] and returns the ids.
  Future<TestGroup> group({
    String name = 'Viaje a Montañita',
    List<String> others = const ['Ana', 'Luis', 'Carla'],
    Currency currency = usd,
  }) async {
    final id = await storage.groups.createGroup(
      name: name,
      icon: 'beach',
      baseCurrency: currency,
      myName: 'Tú',
      otherNames: others,
    );
    final members = await storage.groups.members(id);
    return TestGroup(id, {for (final m in members) m.name: m.id}, currency);
  }

  /// Saves an expense with an equal split, paid by [payer].
  Future<String> equalExpense(
    TestGroup g, {
    required String payer,
    required int amountMinor,
    List<String>? among,
    String description = 'Gasto',
    DateTime? date,
    String? id,
  }) {
    final names = among ?? g.ids.keys.toList();
    final breakdown = _must(
      calculateExpense(
        amountMinor: amountMinor,
        currency: g.currency,
        baseCurrency: g.currency,
        payers: [PayerEntry(g.ids[payer]!, amountMinor)],
        splitType: SplitType.equal,
        entries: [for (final n in names) SplitEntry(g.ids[n]!)],
      ),
    );
    return storage.expenses.save(
      ExpenseDraft(
        id: id,
        groupId: g.id,
        description: description,
        currency: g.currency,
        date: date ?? clock.now,
        breakdown: breakdown,
      ),
    );
  }
}

class TestGroup {
  const TestGroup(this.id, this.ids, this.currency);

  final String id;

  /// `name -> memberId`, in group order.
  final Map<String, String> ids;
  final Currency currency;
}

ExpenseBreakdown _must(Outcome<ExpenseBreakdown> outcome) {
  if (outcome is Valid<ExpenseBreakdown>) return outcome.value;
  throw StateError('expected a valid expense, got $outcome');
}

ExpenseBreakdown mustCalculate(Outcome<ExpenseBreakdown> outcome) =>
    _must(outcome);
