import 'currency.dart';

/// Largest whole-number part accepted when parsing: a trillion units. It keeps
/// every later multiplication (rates, percentages) far from `int` overflow.
const int kMaxWholeDigits = 12;

/// Turns text typed by the user into integer minor units, without `double`.
///
/// Accepts digits with at most one decimal separator (`.` or `,`) and at most
/// [decimals] fraction digits: `"68"`, `"68.5"` and `"68,50"` are all valid for
/// USD (6800, 6850, 6850). Returns `null` for anything else (empty text,
/// letters, two separators, too many decimals, a negative sign, too many
/// digits). A lone separator or a trailing one (`"68."`) is accepted while
/// typing.
int? parseMinor(String text, int decimals) {
  assert(decimals >= 0 && decimals <= 6, 'decimals out of range');
  final value = text.trim();
  if (value.isEmpty) return null;
  var separators = 0;
  var wholeDigits = '';
  var fractionDigits = '';
  var seenSeparator = false;
  for (final unit in value.codeUnits) {
    final isDigit = unit >= 0x30 && unit <= 0x39;
    final isSeparator = unit == 0x2E || unit == 0x2C;
    if (isDigit) {
      if (seenSeparator) {
        fractionDigits += String.fromCharCode(unit);
      } else {
        wholeDigits += String.fromCharCode(unit);
      }
    } else if (isSeparator) {
      separators++;
      seenSeparator = true;
    } else {
      return null;
    }
  }
  if (separators > 1) return null;
  if (wholeDigits.isEmpty && fractionDigits.isEmpty) return null;
  if (fractionDigits.length > decimals) return null;
  if (wholeDigits.length > kMaxWholeDigits) return null;
  final padded = fractionDigits.padRight(decimals, '0');
  return int.parse('${wholeDigits.isEmpty ? '0' : wholeDigits}$padded');
}

/// [minor] as plain editable text with no grouping or symbol, for filling a
/// text field: `6850` with 2 decimals is `"68.50"`; with 0 decimals `"6850"`.
String minorToPlainText(int minor, int decimals) {
  if (minor < 0) {
    throw ArgumentError.value(minor, 'minor', 'must be >= 0');
  }
  if (decimals == 0) return minor.toString();
  final unit = pow10(decimals);
  final fraction = (minor % unit).toString().padLeft(decimals, '0');
  return '${minor ~/ unit}.$fraction';
}
