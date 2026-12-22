// The seven mandatory cases of the work plan, verbatim.
import 'package:split_engine/split_engine.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  group('plan: casos de prueba obligatorios', () {
    test('USD 100.00 en partes iguales entre 3 -> 33.34, 33.33, 33.33', () {
      final result = splitExpense(
        amountMinor: 10000,
        type: SplitType.equal,
        entries: equalAmong(['A', 'B', 'C']),
      );
      expect(sharesOf(result), {'A': 3334, 'B': 3333, 'C': 3333});
      expect(
        (result as Valid<List<ShareAmount>>).value.map((s) => s.shareMinor),
        [3334, 3333, 3333],
      );
    });

    test('USD 10.00 por partes 2:1:1 -> 5.00, 2.50, 2.50', () {
      final result = splitExpense(
        amountMinor: 1000,
        type: SplitType.shares,
        entries: const [
          SplitEntry('A', 2),
          SplitEntry('B', 1),
          SplitEntry('C', 1),
        ],
      );
      expect(sharesOf(result), {'A': 500, 'B': 250, 'C': 250});
    });

    test('USD 0.01 entre 3 -> 0.01, 0.00, 0.00', () {
      final result = splitExpense(
        amountMinor: 1,
        type: SplitType.equal,
        entries: equalAmong(['A', 'B', 'C']),
      );
      expect(sharesOf(result), {'A': 1, 'B': 0, 'C': 0});
    });

    test('A pago 60 y B pago 40, total 100 igual entre A, B y C -> '
        'C paga 26.66 a A y 6.67 a B', () {
      final breakdown = mustCalculate(
        calculateExpense(
          amountMinor: 10000,
          currency: usd,
          baseCurrency: usd,
          payers: const [PayerEntry('A', 6000), PayerEntry('B', 4000)],
          splitType: SplitType.equal,
          entries: equalAmong(['A', 'B', 'C']),
        ),
      );
      final balances = computeBalances(
        memberIds: ['A', 'B', 'C'],
        expenses: [toLedger(breakdown)],
      );
      expect(balances, {'A': 2666, 'B': 667, 'C': -3333});
      expect(settle(balances), const [
        Transfer('C', 'A', 2666),
        Transfer('C', 'B', 667),
      ]);
    });

    test(
      'A debe 10 a B, B debe 10 a C, C debe 10 a A -> ninguna transferencia',
      () {
        // "X owes 10 to Y" = an expense of 10 paid by Y and consumed by X.
        LedgerExpense owes(String debtor, String creditor) => toLedger(
          mustCalculate(
            calculateExpense(
              amountMinor: 1000,
              currency: usd,
              baseCurrency: usd,
              payers: [PayerEntry(creditor, 1000)],
              splitType: SplitType.equal,
              entries: equalAmong([debtor]),
            ),
          ),
        );
        final balances = computeBalances(
          memberIds: ['A', 'B', 'C'],
          expenses: [owes('A', 'B'), owes('B', 'C'), owes('C', 'A')],
        );
        expect(balances, {'A': 0, 'B': 0, 'C': 0});
        expect(settle(balances), isEmpty);
      },
    );

    test('A pago 100 para 4 personas iguales -> B, C y D pagan 25.00 a A', () {
      final breakdown = mustCalculate(
        calculateExpense(
          amountMinor: 10000,
          currency: usd,
          baseCurrency: usd,
          payers: const [PayerEntry('A', 10000)],
          splitType: SplitType.equal,
          entries: equalAmong(['A', 'B', 'C', 'D']),
        ),
      );
      final balances = computeBalances(
        memberIds: ['A', 'B', 'C', 'D'],
        expenses: [toLedger(breakdown)],
      );
      expect(settle(balances), const [
        Transfer('B', 'A', 2500),
        Transfer('C', 'A', 2500),
        Transfer('D', 'A', 2500),
      ]);
    });

    test('cualquier grupo: la suma de saldos es exactamente 0', () {
      final breakdown = mustCalculate(
        calculateExpense(
          amountMinor: 10001,
          currency: usd,
          baseCurrency: usd,
          payers: const [PayerEntry('A', 1), PayerEntry('C', 10000)],
          splitType: SplitType.shares,
          entries: const [
            SplitEntry('A', 3),
            SplitEntry('B', 5),
            SplitEntry('C', 7),
          ],
        ),
      );
      final balances = computeBalances(
        memberIds: ['A', 'B', 'C'],
        expenses: [toLedger(breakdown)],
      );
      expect(balances.values.fold<int>(0, (a, b) => a + b), 0);
    });
  });
}
