/// Exchange rates are stored as integers scaled by one million, never as
/// floating point: `1.0850` is `1085000`.
const int kRateScale = 1000000;

/// Converts [amountMinor] (minor units of the source currency) into minor
/// units of the base currency using a manual [rateScaled].
///
/// [rateScaled] is "base units per 1 source unit" times [kRateScale].
/// Rounds half up, **once**, over the exact value. Uses [BigInt] internally so
/// large amounts cannot overflow.
int convertToBase({
  required int amountMinor,
  required int rateScaled,
  required int fromDecimals,
  required int toDecimals,
}) {
  if (amountMinor < 0) {
    throw ArgumentError.value(amountMinor, 'amountMinor', 'must be >= 0');
  }
  if (rateScaled <= 0) {
    throw ArgumentError.value(rateScaled, 'rateScaled', 'must be > 0');
  }
  final numerator =
      BigInt.from(amountMinor) *
      BigInt.from(rateScaled) *
      BigInt.from(10).pow(toDecimals);
  final denominator =
      BigInt.from(10).pow(fromDecimals) * BigInt.from(kRateScale);
  final rounded =
      (numerator * BigInt.two + denominator) ~/ (denominator * BigInt.two);
  return rounded.toInt();
}
