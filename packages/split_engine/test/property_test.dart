// Randomised tests with a fixed seed. They check the money invariants over
// thousands of generated groups, with 2-20 people, several payers, the four
// split types and multi-currency expenses.
import 'dart:math';

import 'package:split_engine/split_engine.dart';
import 'package:test/test.dart';

import 'helpers.dart';

const int kIterations = 10000;
const int kSeed = 20261221;

/// A currency with 3 decimals, to prove nothing assumes "2".
const Currency kd3 = Currency(
  code: 'KD3',
  symbol: 'K',
  decimals: 3,
  name: 'Test',
);

void main() {
  final currencies = <Currency>[
    usd,
    currencyByCode('EUR')!,
    currencyByCode('JPY')!,
    currencyByCode('CLP')!,
    kd3,
  ];

  test('$kIterations random groups keep every invariant', () {
    final rng = Random(kSeed);
    var expenseCount = 0;
    var transferCount = 0;

    for (var iteration = 0; iteration < kIterations; iteration++) {
      final n = 2 + rng.nextInt(19); // 2..20 people
      final ids = List<String>.generate(n, (i) => 'm$i');
      final base = currencies[rng.nextInt(currencies.length)];
      final ledger = <LedgerExpense>[];

      for (var e = 0, count = 1 + rng.nextInt(6); e < count; e++) {
        final multi = rng.nextInt(3) == 0;
        final currency = multi
            ? currencies[rng.nextInt(currencies.length)]
            : base;
        final amount = _randomAmount(rng);
        final rate = 1 + rng.nextInt(50000000); // 0.000001 .. 50
        final payers = _randomPayers(rng, ids, amount);
        final type = SplitType.values[rng.nextInt(SplitType.values.length)];
        final entries = _randomEntries(rng, ids, type, amount);

        final outcome = calculateExpense(
          amountMinor: amount,
          currency: currency,
          baseCurrency: base,
          rateScaled: rate,
          payers: payers,
          splitType: type,
          entries: entries,
        );

        if (outcome is Invalid<ExpenseBreakdown>) {
          // The only legitimate failure for generated-valid input: the amount
          // is so small it rounds to nothing in the base currency.
          expect(
            outcome.reason,
            InvalidReason.invalidAmount,
            reason: 'iteration $iteration: $outcome',
          );
          continue;
        }
        final b = (outcome as Valid<ExpenseBreakdown>).value;
        expenseCount++;

        // Invariant 1: what the payers paid is the expense amount.
        expect(b.payers.fold<int>(0, (a, p) => a + p.paidMinor), amount);
        // Their base equivalents add up to the converted amount.
        expect(
          b.payers.fold<int>(0, (a, p) => a + p.paidBaseMinor),
          b.amountBaseMinor,
        );
        // Invariant 2: shares add up to the amount in base currency.
        expect(
          b.shares.fold<int>(0, (a, s) => a + s.shareMinor),
          b.amountBaseMinor,
        );
        expect(b.shares.every((s) => s.shareMinor >= 0), isTrue);
        expect(b.payers.every((p) => p.paidBaseMinor >= 0), isTrue);

        // The conversion is the single rounding of the exact value.
        final expectedBase = currency.code == base.code
            ? amount
            : convertToBase(
                amountMinor: amount,
                rateScaled: rate,
                fromDecimals: currency.decimals,
                toDecimals: base.decimals,
              );
        expect(b.amountBaseMinor, expectedBase);

        // Fairness: each part is the exact proportion rounded down or up.
        _expectFair(
          b.shares.map((s) => s.shareMinor).toList(),
          b.shares.map((s) => s.weight).toList(),
          b.amountBaseMinor,
        );
        _expectFair(
          b.payers.map((p) => p.paidBaseMinor).toList(),
          b.payers.map((p) => p.paidMinor).toList(),
          b.amountBaseMinor,
        );

        // Same input, same output.
        final again = calculateExpense(
          amountMinor: amount,
          currency: currency,
          baseCurrency: base,
          rateScaled: rate,
          payers: payers,
          splitType: type,
          entries: entries,
        ) as Valid<ExpenseBreakdown>;
        expect(again.value.shares, b.shares);
        expect(again.value.payers, b.payers);

        ledger.add(toLedger(b));
      }

      // Some real payments between random people.
      final settlements = <LedgerSettlement>[];
      for (var s = 0, count = rng.nextInt(4); s < count; s++) {
        final from = rng.nextInt(n);
        var to = rng.nextInt(n - 1);
        if (to >= from) to++;
        settlements.add(
          LedgerSettlement(
            fromMemberId: ids[from],
            toMemberId: ids[to],
            amountMinor: 1 + rng.nextInt(100000),
          ),
        );
      }

      // Invariant 3: balances add up to exactly 0 (computeBalances also throws).
      final balances = computeBalances(
        memberIds: ids,
        expenses: ledger,
        settlements: settlements,
      );
      expect(balances.values.fold<int>(0, (a, v) => a + v), 0);

      // Settlement: at most n - 1 transfers, all in the right direction.
      final transfers = settle(balances, memberOrder: ids);
      transferCount += transfers.length;
      expect(transfers.length, lessThanOrEqualTo(n - 1));
      for (final t in transfers) {
        expect(t.amountMinor, greaterThan(0));
        expect(balances[t.fromMemberId]!, lessThan(0));
        expect(balances[t.toMemberId]!, greaterThan(0));
      }

      // Applying them leaves every balance at 0.
      final settled = computeBalances(
        memberIds: ids,
        expenses: ledger,
        settlements: [
          ...settlements,
          for (final t in transfers)
            LedgerSettlement(
              fromMemberId: t.fromMemberId,
              toMemberId: t.toMemberId,
              amountMinor: t.amountMinor,
            ),
        ],
      );
      expect(settled.values, everyElement(0), reason: 'iteration $iteration');

      // Deterministic, even if the map is built in another order.
      final reversed = <String, int>{
        for (final id in ids.reversed) id: balances[id]!,
      };
      expect(settle(reversed, memberOrder: ids), transfers);
    }

    // Guard against a test that silently generates nothing.
    expect(expenseCount, greaterThan(kIterations));
    expect(transferCount, greaterThan(kIterations));
  });

  test('one-cent amounts, percentages and zero-decimal currencies', () {
    final rng = Random(kSeed + 1);
    for (var i = 0; i < 2000; i++) {
      final n = 2 + rng.nextInt(19);
      final ids = List<String>.generate(n, (k) => 'm$k');
      // 1..30 minor units: smaller than the number of people most of the time.
      final amount = 1 + rng.nextInt(30);
      for (final type in SplitType.values) {
        final r = splitExpense(
          amountMinor: amount,
          type: type,
          entries: _randomEntries(rng, ids, type, amount),
        ) as Valid<List<ShareAmount>>;
        expect(r.value.fold<int>(0, (a, s) => a + s.shareMinor), amount);
      }
    }
  });

  test('exhaustive: 33.33/33.33/33.34 and every amount 1..2000 add up', () {
    for (var amount = 1; amount <= 2000; amount++) {
      final r = splitExpense(
        amountMinor: amount,
        type: SplitType.percent,
        entries: const [
          SplitEntry('A', 3333),
          SplitEntry('B', 3333),
          SplitEntry('C', 3334),
        ],
      ) as Valid<List<ShareAmount>>;
      expect(r.value.fold<int>(0, (a, s) => a + s.shareMinor), amount);
    }
  });
}

int _randomAmount(Random rng) {
  switch (rng.nextInt(4)) {
    case 0:
      return 1 + rng.nextInt(100); // tiny, includes 1 cent
    case 1:
      return 1 + rng.nextInt(100000);
    case 2:
      return 1 + rng.nextInt(100000000);
    default:
      return 1 + rng.nextInt(4000000000); // up to ~4e9 minor units
  }
}

/// Splits [total] into [parts] non-negative integers that add up to [total].
List<int> _partition(Random rng, int total, int parts) {
  if (parts == 1) return [total];
  final cuts = List<int>.generate(parts - 1, (_) => rng.nextInt(total + 1))
    ..sort();
  final result = <int>[];
  var previous = 0;
  for (final cut in cuts) {
    result.add(cut - previous);
    previous = cut;
  }
  result.add(total - previous);
  return result;
}

/// A non-empty subset of [ids], kept in group order.
List<String> _subset(Random rng, List<String> ids) {
  final chosen = ids.where((_) => rng.nextBool()).toList();
  return chosen.isEmpty ? [ids[rng.nextInt(ids.length)]] : chosen;
}

List<PayerEntry> _randomPayers(Random rng, List<String> ids, int amount) {
  final who = _subset(rng, ids);
  final paid = _partition(rng, amount, who.length);
  return [for (var i = 0; i < who.length; i++) PayerEntry(who[i], paid[i])];
}

List<SplitEntry> _randomEntries(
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
      final weights = [for (final _ in who) rng.nextInt(11)];
      if (weights.every((w) => w == 0)) weights[0] = 1;
      return [
        for (var i = 0; i < who.length; i++) SplitEntry(who[i], weights[i]),
      ];
  }
}

/// Each part must be `floor` or `floor + 1` of `total * weight / sum(weights)`.
void _expectFair(List<int> parts, List<int> weights, int total) {
  // "equal" splits store weight 1 for everyone, which is the right proportion.
  final sum = weights.fold<int>(0, (a, w) => a + w);
  for (var i = 0; i < parts.length; i++) {
    final floor =
        (BigInt.from(total) * BigInt.from(weights[i]) ~/ BigInt.from(sum))
            .toInt();
    expect(parts[i], anyOf(floor, floor + 1), reason: 'part $i of $parts');
  }
}
