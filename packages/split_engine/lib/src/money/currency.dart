import 'package:meta/meta.dart';

/// A currency with its ISO 4217 code, display symbol and minor-unit digits.
///
/// All money in Kenta is an integer in the minor unit of its currency
/// (cents for USD, yen for JPY), so [decimals] is what turns an integer into
/// something a person reads.
@immutable
class Currency {
  const Currency({
    required this.code,
    required this.symbol,
    required this.decimals,
    required this.name,
  }) : assert(decimals >= 0 && decimals <= 6, 'decimals out of range');

  /// ISO 4217 code, e.g. `USD`.
  final String code;

  /// Symbol shown before the amount, e.g. `$`.
  final String symbol;

  /// Number of minor-unit digits (USD 2, JPY 0).
  final int decimals;

  /// English name. Localised names live in the ARB files of the UI.
  final String name;

  /// `10^decimals`: how many minor units make one major unit.
  int get minorPerMajor => pow10(decimals);

  @override
  bool operator ==(Object other) =>
      other is Currency && other.code == code && other.decimals == decimals;

  @override
  int get hashCode => Object.hash(code, decimals);

  @override
  String toString() => 'Currency($code)';
}

/// Exact integer power of ten (no floating point).
int pow10(int exponent) {
  if (exponent < 0) {
    throw ArgumentError.value(exponent, 'exponent', 'must be >= 0');
  }
  var result = 1;
  for (var i = 0; i < exponent; i++) {
    result *= 10;
  }
  return result;
}

const Currency usd = Currency(
  code: 'USD',
  symbol: r'$',
  decimals: 2,
  name: 'US dollar',
);

/// Currencies offered by the app. Decimals follow ISO 4217.
const List<Currency> kCurrencies = <Currency>[
  usd,
  Currency(code: 'EUR', symbol: '€', decimals: 2, name: 'Euro'),
  Currency(code: 'GBP', symbol: '£', decimals: 2, name: 'Pound sterling'),
  Currency(code: 'MXN', symbol: r'MX$', decimals: 2, name: 'Mexican peso'),
  Currency(code: 'COP', symbol: r'COL$', decimals: 2, name: 'Colombian peso'),
  Currency(code: 'PEN', symbol: r'S/', decimals: 2, name: 'Peruvian sol'),
  Currency(code: 'ARS', symbol: r'AR$', decimals: 2, name: 'Argentine peso'),
  Currency(code: 'CLP', symbol: r'CLP$', decimals: 0, name: 'Chilean peso'),
  Currency(code: 'BRL', symbol: r'R$', decimals: 2, name: 'Brazilian real'),
  Currency(code: 'BOB', symbol: 'Bs', decimals: 2, name: 'Bolivian boliviano'),
  Currency(code: 'UYU', symbol: r'$U', decimals: 2, name: 'Uruguayan peso'),
  Currency(code: 'PYG', symbol: '₲', decimals: 0, name: 'Paraguayan guaraní'),
  Currency(code: 'CRC', symbol: '₡', decimals: 2, name: 'Costa Rican colón'),
  Currency(code: 'GTQ', symbol: 'Q', decimals: 2, name: 'Guatemalan quetzal'),
  Currency(code: 'DOP', symbol: r'RD$', decimals: 2, name: 'Dominican peso'),
  Currency(code: 'CAD', symbol: r'CA$', decimals: 2, name: 'Canadian dollar'),
  Currency(code: 'AUD', symbol: r'A$', decimals: 2, name: 'Australian dollar'),
  Currency(code: 'CHF', symbol: 'CHF', decimals: 2, name: 'Swiss franc'),
  Currency(code: 'JPY', symbol: '¥', decimals: 0, name: 'Japanese yen'),
  Currency(code: 'KRW', symbol: '₩', decimals: 0, name: 'South Korean won'),
];

/// Returns the currency with [code], or `null` when it is not in [kCurrencies].
Currency? currencyByCode(String code) {
  for (final currency in kCurrencies) {
    if (currency.code == code) return currency;
  }
  return null;
}
