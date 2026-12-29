import 'package:core_storage/core_storage.dart';
import 'package:split_engine/split_engine.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  group('ExpenseRepository.save', () {
    test(
      'stores the expense, payers and shares exactly as calculated',
      () async {
        final env = TestEnv();
        final g = await env.group();
        final id = await env.equalExpense(
          g,
          payer: 'Tú',
          amountMinor: 6800,
          description: '  Cena en Olón  ',
        );
        final detail = (await env.storage.expenses.get(id))!;
        expect(detail.expense.description, 'Cena en Olón');
        expect(detail.expense.amountMinor, 6800);
        expect(detail.expense.amountBaseMinor, 6800);
        expect(detail.expense.rateToBase, kRateScale);
        expect(detail.expense.currency, 'USD');
        expect(detail.payers.single.paidMinor, 6800);
        expect(detail.shares.map((s) => s.shareMinor), everyElement(1700));
        expect(
          detail.shares.map((s) => s.splitType),
          everyElement(SplitType.equal),
        );
        expect(isUuidV4(id), isTrue);
      },
    );

    test('keeps weights: percent in basis points', () async {
      final env = TestEnv();
      final g = await env.group(others: const ['Ana', 'Luis']);
      final breakdown = mustCalculate(
        calculateExpense(
          amountMinor: 10000,
          currency: usd,
          baseCurrency: usd,
          payers: [PayerEntry(g.ids['Tú']!, 10000)],
          splitType: SplitType.percent,
          entries: [
            SplitEntry(g.ids['Tú']!, 3333),
            SplitEntry(g.ids['Ana']!, 3333),
            SplitEntry(g.ids['Luis']!, 3334),
          ],
        ),
      );
      final id = await env.storage.expenses.save(
        ExpenseDraft(
          groupId: g.id,
          description: 'Renta',
          currency: usd,
          date: env.clock.now,
          breakdown: breakdown,
          category: ExpenseCategory.lodging,
          note: ' nota ',
        ),
      );
      final detail = (await env.storage.expenses.get(id))!;
      expect(detail.shares.map((s) => s.weight).toList()..sort(), [
        3333,
        3333,
        3334,
      ]);
      expect(
        detail.shares.map((s) => s.splitType),
        everyElement(SplitType.percent),
      );
      expect(detail.category, ExpenseCategory.lodging);
      expect(detail.expense.note, 'nota');
    });

    test('foreign currency: stores rate and derived base amounts', () async {
      final env = TestEnv();
      final g = await env.group(others: const ['Ana']);
      final eur = currencyByCode('EUR')!;
      final breakdown = mustCalculate(
        calculateExpense(
          amountMinor: 10000,
          currency: eur,
          baseCurrency: usd,
          rateScaled: 1085000,
          payers: [
            PayerEntry(g.ids['Tú']!, 6000),
            PayerEntry(g.ids['Ana']!, 4000),
          ],
          splitType: SplitType.equal,
          entries: [SplitEntry(g.ids['Tú']!), SplitEntry(g.ids['Ana']!)],
        ),
      );
      final id = await env.storage.expenses.save(
        ExpenseDraft(
          groupId: g.id,
          description: 'Hotel',
          currency: eur,
          date: env.clock.now,
          breakdown: breakdown,
        ),
      );
      final detail = (await env.storage.expenses.get(id))!;
      expect(detail.expense.currency, 'EUR');
      expect(detail.expense.rateToBase, 1085000);
      expect(detail.expense.amountMinor, 10000);
      expect(detail.expense.amountBaseMinor, 10850);
      expect(
        detail.payers.map((p) => p.paidBaseMinor).reduce((a, b) => a + b),
        10850,
      );
      expect(
        detail.shares.map((s) => s.shareMinor).reduce((a, b) => a + b),
        10850,
      );
    });

    test('editing replaces payers and shares and bumps updatedAt', () async {
      final env = TestEnv();
      final g = await env.group(others: const ['Ana']);
      final id = await env.equalExpense(g, payer: 'Tú', amountMinor: 1000);
      final created = (await env.storage.expenses.get(id))!.expense;
      env.clock.advance();
      await env.equalExpense(
        g,
        id: id,
        payer: 'Ana',
        amountMinor: 3000,
        among: const ['Ana'],
        description: 'Editado',
      );
      final detail = (await env.storage.expenses.get(id))!;
      expect(detail.expense.description, 'Editado');
      expect(detail.expense.amountMinor, 3000);
      expect(detail.expense.createdAt, created.createdAt);
      expect(detail.expense.updatedAt, env.clock.now);
      expect(detail.payers.single.memberId, g.ids['Ana']);
      expect(detail.shares.single.memberId, g.ids['Ana']);
      expect(await env.db.select(env.db.expensePayers).get(), hasLength(1));
      expect(await env.db.select(env.db.expenseShares).get(), hasLength(1));
    });

    test('rejects numbers that break the invariants', () async {
      final env = TestEnv();
      final g = await env.group(others: const ['Ana']);
      final ok = mustCalculate(
        calculateExpense(
          amountMinor: 1000,
          currency: usd,
          baseCurrency: usd,
          payers: [PayerEntry(g.ids['Tú']!, 1000)],
          splitType: SplitType.equal,
          entries: [SplitEntry(g.ids['Tú']!), SplitEntry(g.ids['Ana']!)],
        ),
      );
      ExpenseBreakdown tampered({
        List<PayerAmount>? payers,
        List<ShareAmount>? shares,
        int? base,
      }) => ExpenseBreakdown(
        amountMinor: ok.amountMinor,
        amountBaseMinor: base ?? ok.amountBaseMinor,
        rateScaled: ok.rateScaled,
        splitType: ok.splitType,
        payers: payers ?? ok.payers,
        shares: shares ?? ok.shares,
      );
      Future<String> save(ExpenseBreakdown b) => env.storage.expenses.save(
        ExpenseDraft(
          groupId: g.id,
          description: 'x',
          currency: usd,
          date: env.clock.now,
          breakdown: b,
        ),
      );

      // Shares one cent short (invariant 2).
      await expectLater(
        save(
          tampered(
            shares: [
              ShareAmount(g.ids['Tú']!, 500, 1),
              ShareAmount(g.ids['Ana']!, 499, 1),
            ],
          ),
        ),
        throwsA(isA<InvariantViolation>()),
      );
      // Payer paid less than the amount (invariant 1).
      await expectLater(
        save(tampered(payers: [PayerAmount(g.ids['Tú']!, 999, 999)])),
        throwsA(isA<InvariantViolation>()),
      );
      // Base amount that does not match the payers' base.
      await expectLater(
        save(tampered(base: 1001)),
        throwsA(isA<InvariantViolation>()),
      );
      // A member from another group.
      await expectLater(
        save(
          tampered(
            payers: [
              PayerAmount('ffffffff-ffff-4fff-bfff-ffffffffffff', 1000, 1000),
            ],
          ),
        ),
        throwsArgumentError,
      );
      expect(await env.db.select(env.db.expenses).get(), isEmpty);
      expect(await env.db.select(env.db.expensePayers).get(), isEmpty);
    });

    test('a failure in the middle rolls everything back', () async {
      final env = TestEnv();
      final g = await env.group(others: const ['Ana']);
      final ok = mustCalculate(
        calculateExpense(
          amountMinor: 1000,
          currency: usd,
          baseCurrency: usd,
          payers: [PayerEntry(g.ids['Tú']!, 1000)],
          splitType: SplitType.equal,
          entries: [SplitEntry(g.ids['Tú']!), SplitEntry(g.ids['Ana']!)],
        ),
      );
      // Two shares for the same member violate the primary key after the
      // expense row was already written.
      final duplicate = ExpenseBreakdown(
        amountMinor: ok.amountMinor,
        amountBaseMinor: ok.amountBaseMinor,
        rateScaled: ok.rateScaled,
        splitType: ok.splitType,
        payers: ok.payers,
        shares: [
          ShareAmount(g.ids['Tú']!, 500, 1),
          ShareAmount(g.ids['Tú']!, 500, 1),
        ],
      );
      await expectLater(
        env.storage.expenses.save(
          ExpenseDraft(
            groupId: g.id,
            description: 'x',
            currency: usd,
            date: env.clock.now,
            breakdown: duplicate,
          ),
        ),
        throwsA(anything),
      );
      expect(await env.db.select(env.db.expenses).get(), isEmpty);
      expect(await env.db.select(env.db.expensePayers).get(), isEmpty);
    });

    test('validates description and group', () async {
      final env = TestEnv();
      final g = await env.group();
      await expectLater(
        env.equalExpense(g, payer: 'Tú', amountMinor: 100, description: '   '),
        throwsArgumentError,
      );
      await env.storage.groups.deleteGroup(g.id);
      await expectLater(
        env.equalExpense(g, payer: 'Tú', amountMinor: 100),
        throwsArgumentError,
      );
    });

    test('editing an unknown expense id fails', () async {
      final env = TestEnv();
      final g = await env.group();
      await expectLater(
        env.equalExpense(
          g,
          payer: 'Tú',
          amountMinor: 100,
          id: 'ffffffff-ffff-4fff-bfff-ffffffffffff',
        ),
        throwsArgumentError,
      );
    });
  });

  group('delete and undo', () {
    test('soft delete hides the expense, restore brings it back', () async {
      final env = TestEnv();
      final g = await env.group();
      final id = await env.equalExpense(g, payer: 'Tú', amountMinor: 4000);
      env.clock.advance();
      await env.storage.expenses.delete(id);
      expect(await env.storage.expenses.get(id), isNull);
      expect(await env.storage.expenses.list(g.id), isEmpty);
      final raw = (await env.db.select(env.db.expenses).get()).single;
      expect(raw.deletedAt, env.clock.now);
      expect(raw.updatedAt, env.clock.now);

      env.clock.advance();
      await env.storage.expenses.restore(id);
      expect(await env.storage.expenses.get(id), isNotNull);
      expect(
        (await env.db.select(env.db.expenses).get()).single.deletedAt,
        isNull,
      );
    });

    test('a deleted expense leaves the balances; undo puts it back', () async {
      final env = TestEnv();
      final g = await env.group();
      final id = await env.equalExpense(g, payer: 'Tú', amountMinor: 4000);
      await env.storage.expenses.delete(id);
      expect(
        (await env.storage.ledger.load(g.id))!.balances.values,
        everyElement(0),
      );
      await env.storage.expenses.restore(id);
      expect(
        (await env.storage.ledger.load(g.id))!.balances[g.ids['Tú']],
        3000,
      );
    });

    test('delete and restore reject wrong states', () async {
      final env = TestEnv();
      final g = await env.group();
      final id = await env.equalExpense(g, payer: 'Tú', amountMinor: 4000);
      await expectLater(env.storage.expenses.restore(id), throwsArgumentError);
      await env.storage.expenses.delete(id);
      await expectLater(env.storage.expenses.delete(id), throwsArgumentError);
    });
  });

  group('list', () {
    test('newest date first, ties by creation', () async {
      final env = TestEnv();
      final g = await env.group();
      await env.equalExpense(
        g,
        payer: 'Tú',
        amountMinor: 100,
        description: 'antiguo',
        date: DateTime.utc(2026, 12, 18),
      );
      env.clock.advance();
      await env.equalExpense(
        g,
        payer: 'Tú',
        amountMinor: 100,
        description: 'a',
        date: DateTime.utc(2026, 12, 19),
      );
      env.clock.advance();
      await env.equalExpense(
        g,
        payer: 'Tú',
        amountMinor: 100,
        description: 'b',
        date: DateTime.utc(2026, 12, 19),
      );
      final list = await env.storage.expenses.list(g.id);
      expect(list.map((e) => e.expense.description), ['b', 'a', 'antiguo']);
    });

    test('watch emits when an expense is added', () async {
      final env = TestEnv();
      final g = await env.group();
      final counts = <int>[];
      final sub = env.storage.expenses
          .watch(g.id)
          .listen((l) => counts.add(l.length));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await env.equalExpense(g, payer: 'Tú', amountMinor: 100);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();
      expect(counts.first, 0);
      expect(counts.last, 1);
    });
  });

  group('setReceiptPath', () {
    test('sets and clears the photo without touching the numbers', () async {
      final env = TestEnv();
      final g = await env.group();
      final id = await env.equalExpense(g, payer: 'Tú', amountMinor: 6800);
      final before = (await env.storage.expenses.get(id))!;
      expect(before.expense.receiptPath, isNull);

      env.clock.advance(const Duration(minutes: 5));
      await env.storage.expenses.setReceiptPath(id, 'receipts/$id.jpg');
      final withPhoto = (await env.storage.expenses.get(id))!;
      expect(withPhoto.expense.receiptPath, 'receipts/$id.jpg');
      expect(withPhoto.expense.amountMinor, 6800);
      expect(withPhoto.shares.length, before.shares.length);
      expect(
        withPhoto.expense.updatedAt.isAfter(before.expense.updatedAt),
        isTrue,
        reason: 'a restore must be able to tell this edit is newer',
      );

      await env.storage.expenses.setReceiptPath(id, null);
      expect((await env.storage.expenses.get(id))!.expense.receiptPath, isNull);
    });

    test('fails for an unknown or deleted expense', () async {
      final env = TestEnv();
      final g = await env.group();
      final id = await env.equalExpense(g, payer: 'Tú', amountMinor: 100);
      await expectLater(
        env.storage.expenses.setReceiptPath('nope', 'receipts/x.jpg'),
        throwsArgumentError,
      );
      await env.storage.expenses.delete(id);
      await expectLater(
        env.storage.expenses.setReceiptPath(id, 'receipts/x.jpg'),
        throwsArgumentError,
      );
    });
  });

  group('ExpenseRepository.earliestCreatedAt', () {
    test(
      'is null with no expenses, then the oldest one, deleted included',
      () async {
        final env = TestEnv();
        final g = await env.group();
        expect(await env.storage.expenses.earliestCreatedAt(), isNull);
        final first = env.clock.now;
        final firstId = await env.equalExpense(
          g,
          payer: 'Tú',
          amountMinor: 1000,
        );
        env.clock.advance(const Duration(days: 3));
        await env.equalExpense(g, payer: 'Tú', amountMinor: 2000);
        expect(await env.storage.expenses.earliestCreatedAt(), first);
        // Deleting the oldest does not hide when the data started to be used.
        await env.storage.expenses.delete(firstId);
        expect(await env.storage.expenses.earliestCreatedAt(), first);
      },
    );
  });
}
