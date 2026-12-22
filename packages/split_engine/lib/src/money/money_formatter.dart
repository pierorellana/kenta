import 'package:meta/meta.dart';

import 'currency.dart';

/// How the sign of an amount is shown.
enum MoneySign {
  /// Only negative amounts get a sign (`−$5.00`).
  auto,

  /// Positive amounts get `+` too (`+$5.00`); zero has no sign.
  always,

  /// No sign at all (absolute value).
  never,
}

/// The single place where integer minor units become text.
///
/// Defaults match the prototype: `$1,234.56`, with `.` as decimal separator
/// and `,` for thousands, in both Spanish and English.
@immutable
class MoneyFormatter {
  const MoneyFormatter({
    this.decimalSeparator = '.',
    this.groupSeparator = ',',
  });

  final String decimalSeparator;
  final String groupSeparator;

  /// Typographic minus (U+2212), as in the prototype (`−$13.75`).
  static const String minus = '−';

  /// Formats [minor] (integer minor units) of [currency], e.g. `$1,234.56`.
  String format(
    int minor,
    Currency currency, {
    MoneySign sign = MoneySign.auto,
    bool symbol = true,
  }) {
    final negative = minor < 0;
    final text =
        '${symbol ? currency.symbol : ''}${formatNumber(minor.abs(), currency.decimals)}';
    switch (sign) {
      case MoneySign.never:
        return text;
      case MoneySign.auto:
        return negative ? '$minus$text' : text;
      case MoneySign.always:
        if (minor == 0) return text;
        return negative ? '$minus$text' : '+$text';
    }
  }

  /// Formats a non-negative [minor] with [decimals] digits, no symbol.
  String formatNumber(int minor, int decimals) {
    if (minor < 0) {
      throw ArgumentError.value(minor, 'minor', 'must be >= 0');
    }
    final unit = pow10(decimals);
    final whole = minor ~/ unit;
    final fraction = minor % unit;
    final wholeText = _group(whole.toString());
    if (decimals == 0) return wholeText;
    final fractionText = fraction.toString().padLeft(decimals, '0');
    return '$wholeText$decimalSeparator$fractionText';
  }

  String _group(String digits) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(groupSeparator);
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }
}
