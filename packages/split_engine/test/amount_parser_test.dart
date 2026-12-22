import 'package:split_engine/split_engine.dart';
import 'package:test/test.dart';

void main() {
  group('parseMinor', () {
    test('whole numbers and decimals with . or ,', () {
      expect(parseMinor('68', 2), 6800);
      expect(parseMinor('68.5', 2), 6850);
      expect(parseMinor('68,50', 2), 6850);
      expect(parseMinor('0.01', 2), 1);
      expect(parseMinor('.5', 2), 50);
      expect(parseMinor('68.', 2), 6800, reason: 'still typing');
      expect(parseMinor(' 12.34 ', 2), 1234);
      expect(parseMinor('0', 2), 0);
    });

    test('currencies with other decimals', () {
      expect(parseMinor('1500', 0), 1500);
      expect(parseMinor('1500.', 0), 1500);
      expect(parseMinor('1.234', 3), 1234);
      expect(parseMinor('0.000001', 6), 1);
    });

    test('rejects invalid text', () {
      for (final bad in [
        '',
        ' ',
        '.',
        ',',
        'abc',
        '1.2.3',
        '1,2,3',
        '1.2,3',
        '-5',
        '+5',
        '1e5',
        r'$5',
        '12 5',
      ]) {
        expect(parseMinor(bad, 2), isNull, reason: '"$bad"');
      }
    });

    test('rejects more decimals than the currency has', () {
      expect(parseMinor('1.234', 2), isNull);
      expect(parseMinor('1.5', 0), isNull);
    });

    test('rejects numbers too big to be safe', () {
      expect(parseMinor('1' * 12, 2), 1 * 111111111111 * 100);
      expect(parseMinor('1' * 13, 2), isNull);
    });

    test('never goes through double: no float rounding errors', () {
      expect(parseMinor('0.07', 2), 7);
      expect(parseMinor('19.99', 2), 1999);
      expect(parseMinor('1.15', 2), 115);
      expect(parseMinor('4.35', 2), 435);
    });

    test('only ASCII digits count', () {
      expect(parseMinor('１２', 2), isNull); // full-width digits
      expect(parseMinor('٣', 2), isNull); // Arabic-Indic digit
    });
  });

  group('minorToPlainText', () {
    test('round-trips with parseMinor', () {
      for (final decimals in [0, 2, 3]) {
        for (final minor in [0, 1, 9, 10, 99, 100, 1234, 123456789]) {
          final text = minorToPlainText(minor, decimals);
          expect(parseMinor(text, decimals), minor, reason: '$minor/$decimals');
        }
      }
    });

    test('exact text', () {
      expect(minorToPlainText(6850, 2), '68.50');
      expect(minorToPlainText(5, 2), '0.05');
      expect(minorToPlainText(1500, 0), '1500');
    });

    test('rejects negatives', () {
      expect(() => minorToPlainText(-1, 2), throwsArgumentError);
    });
  });
}
