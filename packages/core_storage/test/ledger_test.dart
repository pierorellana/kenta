import 'package:split_engine/split_engine.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  /// The prototype's example, used here only as a test case (the app ships
  /// without sample data): Hospedaje 120 (Ana), Cena 68 (Tú), Gasolina 40
  /// (Luis), Cervezas 24 (Carla), all split equally in 4.
  Future<TestGroup> montanita(TestEnv env) async {
    final g = await env.group();
    await env.equalExpense(
      g,
      payer: 'Ana',
      amountMinor: 12000,
      description: 'Hospedaje',
    );
    await env.equalExpense(
      g,
      payer: 'Tú',
      amountMinor: 6800,
      description: 'Cena en Olón',
    );
    await env.equalExpense(
      g,
      payer: 'Luis',
      amountMinor: 4000,
      description: 'Gasolina',
    );
    await env.equalExpense(
      g,
      payer: 'Carla',
      amountMinor: 2400,
      description: 'Cervezas',
    );
    return g;
  }

  test('balances and suggested payments of the prototype example', () async {
    final env = TestEnv();
    final g = await montanita(env);
    final ledger = (await env.storage.ledger.load(g.id))!;
    expect(ledger.totalSpentBase, 25200);
    expect(ledger.expenseCount, 4);
    expect(ledger.myBalanceMinor, 500);
    expect(ledger.balances[g.ids['Ana']], 5700);
    expect(ledger.balances[g.ids['Luis']], -2300);
    expect(ledger.balances[g.ids['Carla']], -3900);
    expect(ledger.balances.values.fold<int>(0, (a, b) => a + b), 0);
    expect(ledger.transfers, [
      Transfer(g.ids['Carla']!, g.ids['Ana']!, 3900),
      Transfer(g.ids['Luis']!, g.ids['Ana']!, 1800),
      Transfer(g.ids['Luis']!, g.ids['Tú']!, 500),
    ]);
    expect(ledger.members.map((m) => m.name), ['Tú', 'Ana', 'Luis', 'Carla']);
    expect(ledger.me!.name, 'Tú');
  });

  test('marking a payment as done updates balances and suggestions', () async {
    final env = TestEnv();
    final g = await montanita(env);
    await env.storage.settlements.add(
      groupId: g.id,
      fromMemberId: g.ids['Carla']!,
      toMemberId: g.ids['Ana']!,
      amountMinor: 3900,
    );
    final ledger = (await env.storage.ledger.load(g.id))!;
    expect(ledger.balances[g.ids['Carla']], 0);
    expect(ledger.balances[g.ids['Ana']], 1800);
    expect(ledger.transfers, hasLength(2));
    expect(ledger.settlements, hasLength(1));
  });

  test('paying every suggestion leaves the group at zero', () async {
    final env = TestEnv();
    final g = await montanita(env);
    for (final t in (await env.storage.ledger.load(g.id))!.transfers) {
      await env.storage.settlements.add(
        groupId: g.id,
        fromMemberId: t.fromMemberId,
        toMemberId: t.toMemberId,
        amountMinor: t.amountMinor,
      );
    }
    final ledger = (await env.storage.ledger.load(g.id))!;
    expect(ledger.balances.values, everyElement(0));
    expect(ledger.transfers, isEmpty);
  });

  test('un-marking a payment brings the suggestion back', () async {
    final env = TestEnv();
    final g = await montanita(env);
    final id = await env.storage.settlements.add(
      groupId: g.id,
      fromMemberId: g.ids['Luis']!,
      toMemberId: g.ids['Tú']!,
      amountMinor: 500,
    );
    expect((await env.storage.ledger.load(g.id))!.transfers, hasLength(2));
    await env.storage.settlements.remove(id);
    expect((await env.storage.ledger.load(g.id))!.transfers, hasLength(3));
    expect(await env.storage.settlements.list(g.id), isEmpty);
  });

  test('settlements are validated', () async {
    final env = TestEnv();
    final g = await env.group();
    final other = await env.group(name: 'Otro', others: const ['Zoe']);
    Future<String> add(String from, String to, int amount, {String? group}) =>
        env.storage.settlements.add(
          groupId: group ?? g.id,
          fromMemberId: from,
          toMemberId: to,
          amountMinor: amount,
        );
    await expectLater(
      add(g.ids['Ana']!, g.ids['Luis']!, 0),
      throwsArgumentError,
    );
    await expectLater(
      add(g.ids['Ana']!, g.ids['Ana']!, 100),
      throwsArgumentError,
    );
    await expectLater(
      add(g.ids['Ana']!, other.ids['Zoe']!, 100),
      throwsArgumentError,
    );
    await expectLater(
      env.storage.settlements.remove('ffffffff-ffff-4fff-bfff-ffffffffffff'),
      throwsArgumentError,
    );
  });

  test('a group with no expenses has zero balances and no payments', () async {
    final env = TestEnv();
    final g = await env.group();
    final ledger = (await env.storage.ledger.load(g.id))!;
    expect(ledger.balances.values, everyElement(0));
    expect(ledger.transfers, isEmpty);
    expect(ledger.totalSpentBase, 0);
  });

  test('watch emits new ledgers as data changes', () async {
    final env = TestEnv();
    final g = await env.group();
    final mine = <int?>[];
    final sub = env.storage.ledger
        .watch(g.id)
        .listen((l) => mine.add(l?.myBalanceMinor));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await env.equalExpense(g, payer: 'Tú', amountMinor: 4000);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await sub.cancel();
    expect(mine.first, 0);
    expect(mine.last, 3000);
  });

  test(
    'the order of ties follows member position, not insertion luck',
    () async {
      final env = TestEnv();
      final g = await env.group(others: const ['Ana', 'Luis', 'Carla']);
      // Tú paid 10.00 for the four: three debtors owe the same.
      await env.equalExpense(g, payer: 'Tú', amountMinor: 1000);
      final transfers = (await env.storage.ledger.load(g.id))!.transfers;
      expect(transfers.map((t) => t.fromMemberId), [
        g.ids['Ana'],
        g.ids['Luis'],
        g.ids['Carla'],
      ]);
    },
  );
}
