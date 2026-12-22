import 'package:split_engine/split_engine.dart';
import 'package:test/test.dart';

void main() {
  group('allocateLargestRemainder', () {
    test('divides exactly when it can', () {
      expect(allocateLargestRemainder(1000, [2, 1, 1]), [500, 250, 250]);
    });

    test('hands the leftover cent to the first one on a tie', () {
      expect(allocateLargestRemainder(10000, [1, 1, 1]), [3334, 3333, 3333]);
      expect(allocateLargestRemainder(1, [1, 1, 1]), [1, 0, 0]);
      expect(allocateLargestRemainder(2, [1, 1, 1]), [1, 1, 0]);
    });

    test('hands the leftover to the largest remainder, not to the first', () {
      // 10 * [1, 3] / 4 -> exact 2.5 and 7.5; floors 2 and 7; both .5.
      // 100 * [1, 2, 4] / 7 -> 14.28, 28.57, 57.14 -> floors 14, 28, 57 (sum 99)
      // The leftover goes to index 1 (remainder .57).
      expect(allocateLargestRemainder(100, [1, 2, 4]), [14, 29, 57]);
    });

    test('weight 0 always gets 0', () {
      expect(allocateLargestRemainder(100, [0, 1, 0, 1, 1]), [
        0,
        34,
        0,
        33,
        33,
      ]);
    });

    test('is deterministic: same input, same output', () {
      final a = allocateLargestRemainder(9999, [5, 5, 5, 5, 5, 5, 5]);
      final b = allocateLargestRemainder(9999, [5, 5, 5, 5, 5, 5, 5]);
      expect(a, b);
      expect(a.fold<int>(0, (x, y) => x + y), 9999);
    });

    test('does not overflow with very large amounts', () {
      const total = 9000000000000000000; // close to the int64 limit
      final parts = allocateLargestRemainder(total, [3, 3, 3, 1]);
      expect(parts.fold<int>(0, (x, y) => x + y), total);
    });

    test('zero total gives all zeros', () {
      expect(allocateLargestRemainder(0, [1, 2, 3]), [0, 0, 0]);
    });

    test('rejects invalid input', () {
      expect(() => allocateLargestRemainder(-1, [1]), throwsArgumentError);
      expect(() => allocateLargestRemainder(1, []), throwsArgumentError);
      expect(() => allocateLargestRemainder(1, [0, 0]), throwsArgumentError);
      expect(() => allocateLargestRemainder(1, [1, -1]), throwsArgumentError);
    });
  });
}
