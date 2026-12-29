import 'package:split_engine/split_engine.dart';
import 'package:test/test.dart';

void main() {
  const formatter = MoneyFormatter();
  final eur = currencyByCode('EUR')!;
  final jpy = currencyByCode('JPY')!;

  group('MoneyFormatter', () {
    test('USD uses a dot for decimals and a comma for thousands', () {
      expect(formatter.format(123456, usd), r'$1,234.56');
      expect(formatter.format(5, usd), r'$0.05');
      expect(formatter.format(0, usd), r'$0.00');
      expect(formatter.format(25200, usd), r'$252.00');
      expect(formatter.format(100000000, usd), r'$1,000,000.00');
    });

    test('negatives use the typographic minus, like the prototype', () {
      expect(formatter.format(-1375, usd), r'−$13.75');
    });

    test('explicit sign', () {
      expect(formatter.format(500, usd, sign: MoneySign.always), r'+$5.00');
      expect(formatter.format(-500, usd, sign: MoneySign.always), r'−$5.00');
      expect(formatter.format(0, usd, sign: MoneySign.always), r'$0.00');
      expect(formatter.format(-500, usd, sign: MoneySign.never), r'$5.00');
    });

    test('currencies without decimals show no decimal point', () {
      expect(formatter.format(1234567, jpy), '¥1,234,567');
      expect(formatter.format(-5, jpy), '−¥5');
    });

    test('no symbol', () {
      expect(formatter.format(123456, eur, symbol: false), '1,234.56');
    });

    test('separators can be changed in one place', () {
      const es = MoneyFormatter(decimalSeparator: ',', groupSeparator: '.');
      expect(es.format(123456, eur), '€1.234,56');
    });
  });

  group('currencies', () {
    test('decimals follow ISO 4217', () {
      expect(usd.decimals, 2);
      expect(eur.decimals, 2);
      expect(jpy.decimals, 0);
      expect(currencyByCode('CLP')!.decimals, 0);
    });

    test('the table is the full active ISO 4217 list, with unique codes', () {
      final codes = kCurrencies.map((c) => c.code).toList();
      expect(codes.toSet().length, codes.length);
      expect(codes.length, greaterThan(140));
      for (final c in kCurrencies) {
        expect(RegExp(r'^[A-Z]{3}$').hasMatch(c.code), isTrue, reason: c.code);
        expect(c.symbol, isNotEmpty, reason: c.code);
        expect(c.name, isNotEmpty, reason: c.code);
        expect(const [0, 2, 3].contains(c.decimals), isTrue, reason: c.code);
      }
    });

    test('zero- and three-decimal currencies format and convert exactly', () {
      final kwd = currencyByCode('KWD')!;
      final vnd = currencyByCode('VND')!;
      expect(kwd.decimals, 3);
      expect(vnd.decimals, 0);
      expect(MoneyFormatter().format(1234567, kwd), '${kwd.symbol}1,234.567');
      // 10.500 KWD at 3.25 USD per KWD = 34.125 -> 34.13 (rounded once).
      expect(
        convertToBase(
          amountMinor: 10500,
          rateScaled: 3250000,
          fromDecimals: kwd.decimals,
          toDecimals: usd.decimals,
        ),
        3413,
      );
    });

    test('unknown code returns null', () {
      expect(currencyByCode('XXX'), isNull);
    });

    test('pow10 is exact', () {
      expect(pow10(0), 1);
      expect(pow10(2), 100);
      expect(pow10(6), 1000000);
      expect(() => pow10(-1), throwsArgumentError);
    });
  });

  group('convertToBase', () {
    test('EUR to USD at 1.08', () {
      expect(
        convertToBase(
          amountMinor: 1000,
          rateScaled: 1080000,
          fromDecimals: 2,
          toDecimals: 2,
        ),
        1080,
      );
    });

    test('JPY (0 decimals) to USD at 0.0067', () {
      expect(
        convertToBase(
          amountMinor: 10000,
          rateScaled: 6700,
          fromDecimals: 0,
          toDecimals: 2,
        ),
        6700,
      );
    });

    test('USD to JPY at 150', () {
      expect(
        convertToBase(
          amountMinor: 10000,
          rateScaled: 150000000,
          fromDecimals: 2,
          toDecimals: 0,
        ),
        15000,
      );
    });

    test('rounds half up, once', () {
      // 0.05 * 1.1 = 0.055 -> 0.06
      expect(
        convertToBase(
          amountMinor: 5,
          rateScaled: 1100000,
          fromDecimals: 2,
          toDecimals: 2,
        ),
        6,
      );
      // 0.01 * 0.4 = 0.004 -> 0.00
      expect(
        convertToBase(
          amountMinor: 1,
          rateScaled: 400000,
          fromDecimals: 2,
          toDecimals: 2,
        ),
        0,
      );
    });

    test('handles very large amounts without overflow', () {
      expect(
        convertToBase(
          amountMinor: 900000000000000,
          rateScaled: 50000000,
          fromDecimals: 2,
          toDecimals: 2,
        ),
        45000000000000000,
      );
    });

    test('rejects invalid input', () {
      expect(
        () => convertToBase(
          amountMinor: -1,
          rateScaled: 1,
          fromDecimals: 2,
          toDecimals: 2,
        ),
        throwsArgumentError,
      );
      expect(
        () => convertToBase(
          amountMinor: 1,
          rateScaled: 0,
          fromDecimals: 2,
          toDecimals: 2,
        ),
        throwsArgumentError,
      );
    });
  });
}
