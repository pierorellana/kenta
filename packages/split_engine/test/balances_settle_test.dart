import 'package:split_engine/split_engine.dart';
import 'package:test/test.dart';

void main() {
  group('computeBalances', () {
    test('payments move debtors up and creditors down towards zero', () {
      // B paid 10 for A. A owes 10.
      final expense = LedgerExpense(paidBase: {'B': 1000}, shares: {'A': 1000});
      expect(computeBalances(memberIds: ['A', 'B'], expenses: [expense]), {
        'A': -1000,
        'B': 1000,
      });
      // A pays B the 10: everything is settled.
      expect(
        computeBalances(
          memberIds: ['A', 'B'],
          expenses: [expense],
          settlements: const [
            LedgerSettlement(
              fromMemberId: 'A',
              toMemberId: 'B',
              amountMinor: 1000,
            ),
          ],
        ),
        {'A': 0, 'B': 0},
      );
    });

    test('a partial payment reduces the debt', () {
      final expense = LedgerExpense(paidBase: {'B': 1000}, shares: {'A': 1000});
      expect(
        computeBalances(
          memberIds: ['A', 'B'],
          expenses: [expense],
          settlements: const [
            LedgerSettlement(
              fromMemberId: 'A',
              toMemberId: 'B',
              amountMinor: 400,
            ),
          ],
        ),
        {'A': -600, 'B': 600},
      );
    });

    test('keeps the order of memberIds', () {
      final balances = computeBalances(
        memberIds: ['Z', 'A', 'M'],
        expenses: const [],
      );
      expect(balances.keys.toList(), ['Z', 'A', 'M']);
    });

    test('an expense whose paid and shares differ breaks the invariant', () {
      expect(
        () => computeBalances(
          memberIds: ['A', 'B'],
          expenses: [
            LedgerExpense(paidBase: {'A': 1000}, shares: {'A': 999}),
          ],
        ),
        throwsA(isA<InvariantViolation>()),
      );
    });

    test('unknown members and duplicates are rejected', () {
      expect(
        () => computeBalances(
          memberIds: ['A'],
          expenses: [
            LedgerExpense(paidBase: {'X': 1}, shares: {'X': 1}),
          ],
        ),
        throwsArgumentError,
      );
      expect(
        () => computeBalances(memberIds: ['A', 'A'], expenses: const []),
        throwsArgumentError,
      );
    });
  });

  group('settle', () {
    test('no balances, no transfers', () {
      expect(settle(<String, int>{}), isEmpty);
      expect(settle({'A': 0, 'B': 0}), isEmpty);
    });

    test('prototype example (Montañita): 3 transfers', () {
      // Tu paid 68, Ana 120, Luis 40, Carla 24; 252 split equally in 4.
      final balances = <String, int>{
        'Tu': 500,
        'Ana': 5700,
        'Luis': -2300,
        'Carla': -3900,
      };
      expect(settle(balances), const [
        Transfer('Carla', 'Ana', 3900),
        Transfer('Luis', 'Ana', 1800),
        Transfer('Luis', 'Tu', 500),
      ]);
    });

    test('equal balances are ordered by position in the group', () {
      final balances = <String, int>{'A': 500, 'B': 500, 'C': -500, 'D': -500};
      expect(settle(balances), const [
        Transfer('C', 'A', 500),
        Transfer('D', 'B', 500),
      ]);
      // Same balances, different group order, different but stable result.
      expect(settle(balances, memberOrder: ['B', 'A', 'D', 'C']), const [
        Transfer('D', 'B', 500),
        Transfer('C', 'A', 500),
      ]);
    });

    test('the result does not depend on map insertion order when memberOrder is given', () {
      final order = ['A', 'B', 'C', 'D', 'E'];
      final forward = <String, int>{
        'A': 700,
        'B': -300,
        'C': 700,
        'D': -300,
        'E': -800,
      };
      final shuffled = <String, int>{
        'E': -800,
        'C': 700,
        'A': 700,
        'D': -300,
        'B': -300,
      };
      expect(
        settle(shuffled, memberOrder: order),
        settle(forward, memberOrder: order),
      );
    });

    test('uses at most n - 1 transfers', () {
      final balances = <String, int>{
        'A': 1000,
        'B': 1000,
        'C': -700,
        'D': -700,
        'E': -600,
      };
      expect(settle(balances).length, lessThanOrEqualTo(4));
    });

    test('rejects balances that do not add up to zero', () {
      expect(
        () => settle({'A': 1, 'B': 0}),
        throwsA(isA<InvariantViolation>()),
      );
    });

    test('rejects a memberOrder that does not match', () {
      expect(() => settle({'A': 0}, memberOrder: ['B']), throwsArgumentError);
      expect(
        () => settle({'A': 0}, memberOrder: ['A', 'A']),
        throwsArgumentError,
      );
    });

    test('applying the suggested transfers leaves everyone at zero', () {
      final expense = LedgerExpense(
        paidBase: {'A': 6000, 'B': 4000},
        shares: {'A': 3334, 'B': 3333, 'C': 3333},
      );
      final ids = ['A', 'B', 'C'];
      final balances = computeBalances(memberIds: ids, expenses: [expense]);
      final transfers = settle(balances);
      final after = computeBalances(
        memberIds: ids,
        expenses: [expense],
        settlements: [
          for (final t in transfers)
            LedgerSettlement(
              fromMemberId: t.fromMemberId,
              toMemberId: t.toMemberId,
              amountMinor: t.amountMinor,
            ),
        ],
      );
      expect(after.values, everyElement(0));
    });
  });
}
