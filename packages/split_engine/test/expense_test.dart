import 'package:split_engine/split_engine.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  final eur = currencyByCode('EUR')!;
  final jpy = currencyByCode('JPY')!;

  group('calculateExpense', () {
    test('same currency: rate is forced to 1 and amounts are kept', () {
      final b = mustCalculate(
        calculateExpense(
          amountMinor: 6800,
          currency: usd,
          baseCurrency: usd,
          rateScaled: 999,
          payers: const [PayerEntry('Tu', 6800)],
          splitType: SplitType.equal,
          entries: equalAmong(['Tu', 'Ana', 'Luis', 'Carla']),
        ),
      );
      expect(b.amountBaseMinor, 6800);
      expect(b.rateScaled, kRateScale);
      expect(b.shares.map((s) => s.shareMinor), [1700, 1700, 1700, 1700]);
    });

    test(
      'foreign currency: converts once and shares add up to the base amount',
      () {
        // 100.00 EUR at 1.0850 -> 108.50 USD, split in 3.
        final b = mustCalculate(
          calculateExpense(
            amountMinor: 10000,
            currency: eur,
            baseCurrency: usd,
            rateScaled: 1085000,
            payers: const [PayerEntry('A', 6000), PayerEntry('B', 4000)],
            splitType: SplitType.equal,
            entries: equalAmong(['A', 'B', 'C']),
          ),
        );
        expect(b.amountBaseMinor, 10850);
        expect(b.payers.map((p) => p.paidBaseMinor), [6510, 4340]);
        expect(b.payers.fold<int>(0, (a, p) => a + p.paidBaseMinor), 10850);
        expect(b.shares.map((s) => s.shareMinor), [3617, 3617, 3616]);
        expect(b.rateScaled, 1085000);
      },
    );

    test(
      'payers are converted with the largest remainder so they still add up',
      () {
        // 3.00 EUR at 1.005 -> 3.015 -> 3.02 USD; payers 1.00 + 2.00.
        final b = mustCalculate(
          calculateExpense(
            amountMinor: 300,
            currency: eur,
            baseCurrency: usd,
            rateScaled: 1005000,
            payers: const [PayerEntry('A', 100), PayerEntry('B', 200)],
            splitType: SplitType.equal,
            entries: equalAmong(['A', 'B']),
          ),
        );
        expect(b.amountBaseMinor, 302);
        expect(b.payers.fold<int>(0, (a, p) => a + p.paidBaseMinor), 302);
      },
    );

    test('JPY expense in a USD group', () {
      final b = mustCalculate(
        calculateExpense(
          amountMinor: 15000,
          currency: jpy,
          baseCurrency: usd,
          rateScaled: 6700,
          payers: const [PayerEntry('A', 15000)],
          splitType: SplitType.equal,
          entries: equalAmong(['A', 'B', 'C']),
        ),
      );
      expect(b.amountBaseMinor, 10050);
      expect(b.shares.map((s) => s.shareMinor), [3350, 3350, 3350]);
    });

    test('USD expense in a JPY group', () {
      final b = mustCalculate(
        calculateExpense(
          amountMinor: 1000,
          currency: usd,
          baseCurrency: jpy,
          rateScaled: 150000000,
          payers: const [PayerEntry('A', 1000)],
          splitType: SplitType.equal,
          entries: equalAmong(['A', 'B', 'C']),
        ),
      );
      expect(b.amountBaseMinor, 1500);
      expect(b.shares.map((s) => s.shareMinor), [500, 500, 500]);
    });

    test('payers that do not add up report what is missing', () {
      final r = calculateExpense(
        amountMinor: 1000,
        currency: usd,
        baseCurrency: usd,
        payers: const [PayerEntry('A', 400), PayerEntry('B', 500)],
        splitType: SplitType.equal,
        entries: equalAmong(['A', 'B']),
      ) as Invalid<ExpenseBreakdown>;
      expect(r.reason, InvalidReason.payersSumMismatch);
      expect(r.remaining, 100);
    });

    test('an invalid split is reported with how much is missing', () {
      final r = calculateExpense(
        amountMinor: 1000,
        currency: usd,
        baseCurrency: usd,
        payers: const [PayerEntry('A', 1000)],
        splitType: SplitType.exact,
        entries: const [SplitEntry('A', 200), SplitEntry('B', 300)],
      ) as Invalid<ExpenseBreakdown>;
      expect(r.reason, InvalidReason.splitSumMismatch);
      expect(r.remaining, 500);
    });

    test('invalid amount, rate and missing payers', () {
      Invalid<ExpenseBreakdown> run({
        int amount = 100,
        int rate = 1000000,
        Currency currency = usd,
        List<PayerEntry> payers = const [PayerEntry('A', 100)],
      }) => calculateExpense(
        amountMinor: amount,
        currency: currency,
        baseCurrency: usd,
        rateScaled: rate,
        payers: payers,
        splitType: SplitType.equal,
        entries: equalAmong(['A']),
      ) as Invalid<ExpenseBreakdown>;
      expect(run(amount: 0).reason, InvalidReason.invalidAmount);
      expect(run(currency: eur, rate: 0).reason, InvalidReason.invalidRate);
      expect(run(payers: const []).reason, InvalidReason.noPayers);
    });

    test('an amount that rounds to zero in the base currency is invalid', () {
      final r = calculateExpense(
        amountMinor: 1,
        currency: jpy,
        baseCurrency: usd,
        rateScaled: 1000, // 0.001 USD per yen -> 0.1 cent
        payers: const [PayerEntry('A', 1)],
        splitType: SplitType.equal,
        entries: equalAmong(['A']),
      ) as Invalid<ExpenseBreakdown>;
      expect(r.reason, InvalidReason.invalidAmount);
    });

    test('shares keep the weight to be stored (percent in basis points)', () {
      final b = mustCalculate(
        calculateExpense(
          amountMinor: 10000,
          currency: usd,
          baseCurrency: usd,
          payers: const [PayerEntry('A', 10000)],
          splitType: SplitType.percent,
          entries: const [
            SplitEntry('A', 3333),
            SplitEntry('B', 3333),
            SplitEntry('C', 3334),
          ],
        ),
      );
      expect(b.shares.map((s) => s.weight), [3333, 3333, 3334]);
      expect(b.splitType, SplitType.percent);
    });
  });
}
