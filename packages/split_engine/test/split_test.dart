import 'package:split_engine/split_engine.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  group('splitExpense: equal', () {
    test('only the selected people get a part', () {
      final r = splitExpense(
        amountMinor: 6800,
        type: SplitType.equal,
        entries: equalAmong(['Tu', 'Ana', 'Luis', 'Carla']),
      );
      expect(sharesOf(r), {
        'Tu': 1700,
        'Ana': 1700,
        'Luis': 1700,
        'Carla': 1700,
      });
    });

    test('one person takes it all', () {
      final r = splitExpense(
        amountMinor: 999,
        type: SplitType.equal,
        entries: equalAmong(['A']),
      );
      expect(sharesOf(r), {'A': 999});
    });

    test('stores weight 1 for equal', () {
      final r = splitExpense(
        amountMinor: 100,
        type: SplitType.equal,
        entries: equalAmong(['A', 'B']),
      ) as Valid<List<ShareAmount>>;
      expect(r.value.map((s) => s.weight), [1, 1]);
    });
  });

  group('splitExpense: exact', () {
    test('uses exactly what was typed', () {
      final r = splitExpense(
        amountMinor: 1000,
        type: SplitType.exact,
        entries: const [SplitEntry('A', 333), SplitEntry('B', 667)],
      );
      expect(sharesOf(r), {'A': 333, 'B': 667});
    });

    test('reports how much is missing', () {
      final r = splitExpense(
        amountMinor: 1000,
        type: SplitType.exact,
        entries: const [SplitEntry('A', 300), SplitEntry('B', 600)],
      );
      expect(r, isA<Invalid<List<ShareAmount>>>());
      final invalid = r as Invalid<List<ShareAmount>>;
      expect(invalid.reason, InvalidReason.splitSumMismatch);
      expect(invalid.remaining, 100);
    });

    test('reports how much is in excess as a negative', () {
      final r = splitExpense(
        amountMinor: 1000,
        type: SplitType.exact,
        entries: const [SplitEntry('A', 700), SplitEntry('B', 600)],
      ) as Invalid<List<ShareAmount>>;
      expect(r.remaining, -300);
    });

    test('foreign currency: converts in proportion and rounds once', () {
      // 10.00 typed as 3.00 + 7.00 in another currency whose base amount is
      // 10.01: the base parts must still add up to 10.01.
      final r = splitExpense(
        amountMinor: 1000,
        amountBaseMinor: 1001,
        type: SplitType.exact,
        entries: const [SplitEntry('A', 300), SplitEntry('B', 700)],
      ) as Valid<List<ShareAmount>>;
      expect(r.value.fold<int>(0, (a, s) => a + s.shareMinor), 1001);
      expect(r.value.map((s) => s.weight), [300, 700]);
    });
  });

  group('splitExpense: percent', () {
    test('33.33 / 33.33 / 33.34 of 100.00', () {
      final r = splitExpense(
        amountMinor: 10000,
        type: SplitType.percent,
        entries: const [
          SplitEntry('A', 3333),
          SplitEntry('B', 3333),
          SplitEntry('C', 3334),
        ],
      );
      expect(sharesOf(r), {'A': 3333, 'B': 3333, 'C': 3334});
    });

    test('33.33 x 3 is invalid and is 0.01% short', () {
      final r = splitExpense(
        amountMinor: 10000,
        type: SplitType.percent,
        entries: const [
          SplitEntry('A', 3333),
          SplitEntry('B', 3333),
          SplitEntry('C', 3333),
        ],
      ) as Invalid<List<ShareAmount>>;
      expect(r.reason, InvalidReason.splitSumMismatch);
      expect(r.remaining, 1);
    });

    test('percentages that do not divide cents evenly still add up', () {
      final r = splitExpense(
        amountMinor: 1,
        type: SplitType.percent,
        entries: const [SplitEntry('A', 5000), SplitEntry('B', 5000)],
      );
      expect(sharesOf(r), {'A': 1, 'B': 0});
    });
  });

  group('splitExpense: shares', () {
    test('zero total parts is invalid', () {
      final r = splitExpense(
        amountMinor: 100,
        type: SplitType.shares,
        entries: const [SplitEntry('A', 0), SplitEntry('B', 0)],
      ) as Invalid<List<ShareAmount>>;
      expect(r.reason, InvalidReason.noShares);
    });

    test('a person with 0 parts pays nothing', () {
      final r = splitExpense(
        amountMinor: 100,
        type: SplitType.shares,
        entries: const [SplitEntry('A', 0), SplitEntry('B', 3)],
      );
      expect(sharesOf(r), {'A': 0, 'B': 100});
    });
  });

  group('splitExpense: validation', () {
    test('amount must be positive', () {
      final r = splitExpense(
        amountMinor: 0,
        type: SplitType.equal,
        entries: equalAmong(['A']),
      ) as Invalid<List<ShareAmount>>;
      expect(r.reason, InvalidReason.invalidAmount);
    });

    test('needs participants', () {
      final r = splitExpense(
        amountMinor: 100,
        type: SplitType.equal,
        entries: const [],
      ) as Invalid<List<ShareAmount>>;
      expect(r.reason, InvalidReason.noParticipants);
    });

    test('negative weights are rejected', () {
      for (final type in [
        SplitType.exact,
        SplitType.percent,
        SplitType.shares,
      ]) {
        final r = splitExpense(
          amountMinor: 100,
          type: type,
          entries: const [SplitEntry('A', -1), SplitEntry('B', 101)],
        ) as Invalid<List<ShareAmount>>;
        expect(r.reason, InvalidReason.negativeValue, reason: '$type');
      }
    });

    test('duplicate members are a programming error', () {
      expect(
        () => splitExpense(
          amountMinor: 100,
          type: SplitType.equal,
          entries: equalAmong(['A', 'A']),
        ),
        throwsArgumentError,
      );
    });

    test('order of entries decides ties, so it is deterministic', () {
      final ab = sharesOf(
        splitExpense(
          amountMinor: 1,
          type: SplitType.equal,
          entries: equalAmong(['A', 'B']),
        ),
      );
      final ba = sharesOf(
        splitExpense(
          amountMinor: 1,
          type: SplitType.equal,
          entries: equalAmong(['B', 'A']),
        ),
      );
      expect(ab, {'A': 1, 'B': 0});
      expect(ba, {'A': 0, 'B': 1});
    });
  });
}
