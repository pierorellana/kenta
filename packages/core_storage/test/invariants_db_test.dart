// Milestone criterion: the money invariants are checked against the real
// database, with raw SQL, after random groups were written through the
// repositories (create, edit, delete, undo, register payments).
import 'dart:math';

import 'package:core_storage/core_storage.dart';
import 'package:split_engine/split_engine.dart';
import 'package:test/test.dart';

import 'support.dart';

const int kGroups = 300;
const int kSeed = 20261222;

void main() {
  test('$kGroups random groups keep the four invariants inside the database', () async {
    final rng = Random(kSeed);
    final env = TestEnv(seed: kSeed);
    final currencies = [
      usd,
      currencyByCode('EUR')!,
      currencyByCode('JPY')!,
      currencyByCode('CLP')!,
    ];
    final groupIds = <String>[];
    var payments = 0;

    for (var i = 0; i < kGroups; i++) {
      final n = 2 + rng.nextInt(11); // 2..12 people
      final base = currencies[rng.nextInt(currencies.length)];
      final others = [for (var k = 1; k < n; k++) 'Persona $k'];
      final groupId = await env.storage.groups.createGroup(
        name: 'Grupo $i',
        icon: 'x',
        baseCurrency: base,
        myName: 'Tú',
        otherNames: others,
      );
      groupIds.add(groupId);
      final members = await env.storage.groups.members(groupId);
      final ids = members.map((m) => m.id).toList();
      final saved = <String>[];

      for (var e = 0, count = 1 + rng.nextInt(6); e < count; e++) {
        final currency = rng.nextInt(3) == 0
            ? currencies[rng.nextInt(currencies.length)]
            : base;
        final amount = _amount(rng);
        final type = SplitType.values[rng.nextInt(SplitType.values.length)];
        final outcome = calculateExpense(
          amountMinor: amount,
          currency: currency,
          baseCurrency: base,
          rateScaled: 1 + rng.nextInt(20000000),
          payers: _payers(rng, ids, amount),
          splitType: type,
          entries: _entries(rng, ids, type, amount),
        );
        if (outcome is! Valid<ExpenseBreakdown>) continue; // rounds to nothing
        env.clock.advance(const Duration(seconds: 1));
        saved.add(
          await env.storage.expenses.save(
            ExpenseDraft(
              groupId: groupId,
              description: 'Gasto $e',
              currency: currency,
              date: env.clock.now,
              breakdown: outcome.value,
            ),
          ),
        );
      }

      // Delete some, undo some.
      for (final id in saved) {
        if (rng.nextInt(5) == 0) {
          await env.storage.expenses.delete(id);
          if (rng.nextBool()) await env.storage.expenses.restore(id);
        }
      }

      // Register the first suggested payments, sometimes all of them.
      final ledger = (await env.storage.ledger.load(groupId))!;
      final take = rng.nextBool()
          ? ledger.transfers.length
          : rng.nextInt(ledger.transfers.length + 1);
      for (final t in ledger.transfers.take(take)) {
        await env.storage.settlements.add(
          groupId: groupId,
          fromMemberId: t.fromMemberId,
          toMemberId: t.toMemberId,
          amountMinor: t.amountMinor,
        );
        payments++;
      }
    }
    expect(payments, greaterThan(100));

    // ---- Invariant 1: what the payers paid equals the expense amount ----
    expect(
      await _count(
        env,
        '''
        SELECT COUNT(*) FROM expenses e
        WHERE e.amount_minor <>
          (SELECT COALESCE(SUM(paid_minor), 0) FROM expense_payers p WHERE p.expense_id = e.id)''',
      ),
      0,
    );
    // ... and so does their base-currency equivalent.
    expect(
      await _count(
        env,
        '''
        SELECT COUNT(*) FROM expenses e
        WHERE e.amount_base_minor <>
          (SELECT COALESCE(SUM(paid_base_minor), 0) FROM expense_payers p WHERE p.expense_id = e.id)''',
      ),
      0,
    );

    // ---- Invariant 2: the shares add up to the amount in base currency ----
    expect(
      await _count(
        env,
        '''
        SELECT COUNT(*) FROM expenses e
        WHERE e.amount_base_minor <>
          (SELECT COALESCE(SUM(share_minor), 0) FROM expense_shares s WHERE s.expense_id = e.id)''',
      ),
      0,
    );
    // Every expense has at least one payer and one participant.
    expect(
      await _count(
        env,
        '''
        SELECT COUNT(*) FROM expenses e
        WHERE NOT EXISTS (SELECT 1 FROM expense_payers p WHERE p.expense_id = e.id)
           OR NOT EXISTS (SELECT 1 FROM expense_shares s WHERE s.expense_id = e.id)''',
      ),
      0,
    );

    // ---- Invariant 3: balances of every group add up to exactly 0 ----
    // In SQL: paid - shares + settlements sent - settlements received.
    expect(
      await _count(env, '''
        SELECT COUNT(*) FROM groups g
        WHERE
          (SELECT COALESCE(SUM(p.paid_base_minor), 0) FROM expense_payers p
             JOIN expenses e ON e.id = p.expense_id
             WHERE e.group_id = g.id AND e.deleted_at IS NULL)
          -
          (SELECT COALESCE(SUM(s.share_minor), 0) FROM expense_shares s
             JOIN expenses e ON e.id = s.expense_id
             WHERE e.group_id = g.id AND e.deleted_at IS NULL)
          <> 0'''),
      0,
    );
    // Through the repositories, and after applying every pending suggestion.
    for (final id in groupIds) {
      final ledger = (await env.storage.ledger.load(id))!;
      expect(ledger.balances.values.fold<int>(0, (a, b) => a + b), 0);
      expect(
        ledger.transfers.length,
        lessThanOrEqualTo(max(0, ledger.members.length - 1)),
      );
      for (final t in ledger.transfers) {
        await env.storage.settlements.add(
          groupId: id,
          fromMemberId: t.fromMemberId,
          toMemberId: t.toMemberId,
          amountMinor: t.amountMinor,
        );
      }
      final settled = (await env.storage.ledger.load(id))!;
      expect(settled.balances.values, everyElement(0), reason: 'group $id');
      expect(settled.transfers, isEmpty);
    }

    // ---- Invariant 4: no money column holds anything but integers ----
    const moneyColumns = <String, List<String>>{
      'expenses': ['amount_minor', 'rate_to_base', 'amount_base_minor'],
      'expense_payers': ['paid_minor', 'paid_base_minor'],
      'expense_shares': ['share_minor', 'weight'],
      'settlements': ['amount_minor'],
    };
    for (final entry in moneyColumns.entries) {
      final info = await env.db
          .customSelect('PRAGMA table_info(${entry.key})')
          .get();
      final declared = {
        for (final r in info) r.read<String>('name'): r.read<String>('type'),
      };
      for (final column in entry.value) {
        expect(
          declared[column],
          'INTEGER',
          reason: '${entry.key}.$column is declared INTEGER',
        );
        expect(
          await _count(
            env,
            "SELECT COUNT(*) FROM ${entry.key} WHERE typeof($column) <> 'integer'",
          ),
          0,
          reason: '${entry.key}.$column holds only integers',
        );
      }
    }

    // ---- Every record has a UUID v4 ----
    for (final table in ['groups', 'members', 'expenses', 'settlements']) {
      final ids = await env.db.customSelect('SELECT id FROM $table').get();
      expect(ids, isNotEmpty);
      expect(
        ids.every((r) => isUuidV4(r.read<String>('id'))),
        isTrue,
        reason: table,
      );
    }
    // Exactly one "Tú" per group.
    expect(
      await _count(
        env,
        '''
        SELECT COUNT(*) FROM groups g
        WHERE (SELECT COUNT(*) FROM members m WHERE m.group_id = g.id AND m.is_me = 1) <> 1''',
      ),
      0,
    );
  });
}

Future<int> _count(TestEnv env, String sql) async =>
    (await env.db.customSelect(sql).getSingle()).data.values.first! as int;

int _amount(Random rng) {
  switch (rng.nextInt(3)) {
    case 0:
      return 1 + rng.nextInt(100);
    case 1:
      return 1 + rng.nextInt(100000);
    default:
      return 1 + rng.nextInt(2000000000);
  }
}

List<int> _partition(Random rng, int total, int parts) {
  if (parts == 1) return [total];
  final cuts = List<int>.generate(parts - 1, (_) => rng.nextInt(total + 1))
    ..sort();
  final out = <int>[];
  var previous = 0;
  for (final cut in cuts) {
    out.add(cut - previous);
    previous = cut;
  }
  out.add(total - previous);
  return out;
}

List<String> _subset(Random rng, List<String> ids) {
  final chosen = ids.where((_) => rng.nextBool()).toList();
  return chosen.isEmpty ? [ids[rng.nextInt(ids.length)]] : chosen;
}

List<PayerEntry> _payers(Random rng, List<String> ids, int amount) {
  final who = _subset(rng, ids);
  final paid = _partition(rng, amount, who.length);
  return [for (var i = 0; i < who.length; i++) PayerEntry(who[i], paid[i])];
}

List<SplitEntry> _entries(
  Random rng,
  List<String> ids,
  SplitType type,
  int amount,
) {
  final who = _subset(rng, ids);
  switch (type) {
    case SplitType.equal:
      return [for (final id in who) SplitEntry(id)];
    case SplitType.exact:
      final parts = _partition(rng, amount, who.length);
      return [
        for (var i = 0; i < who.length; i++) SplitEntry(who[i], parts[i]),
      ];
    case SplitType.percent:
      final parts = _partition(rng, kPercentTotal, who.length);
      return [
        for (var i = 0; i < who.length; i++) SplitEntry(who[i], parts[i]),
      ];
    case SplitType.shares:
      final weights = [for (final _ in who) rng.nextInt(8)];
      if (weights.every((w) => w == 0)) weights[0] = 1;
      return [
        for (var i = 0; i < who.length; i++) SplitEntry(who[i], weights[i]),
      ];
  }
}
