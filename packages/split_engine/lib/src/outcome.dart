import 'package:meta/meta.dart';

/// Why a calculation could not produce a result.
///
/// The UI turns these into messages ("Faltan $X"); the engine never builds
/// text.
enum InvalidReason {
  /// The expense amount is not a positive integer.
  invalidAmount,

  /// The exchange rate is missing or not positive.
  invalidRate,

  /// No payers were given.
  noPayers,

  /// Amounts paid do not add up to the expense amount.
  payersSumMismatch,

  /// No participants were given.
  noParticipants,

  /// A weight, percentage or amount is negative.
  negativeValue,

  /// In "exact" the parts do not add up to the amount; in "percent" they do
  /// not add up to 100%.
  splitSumMismatch,

  /// In "shares" the total number of parts is 0.
  noShares,
}

/// Result of a validated calculation: either [Valid] or [Invalid].
@immutable
sealed class Outcome<T> {
  const Outcome();
}

/// A successful calculation.
final class Valid<T> extends Outcome<T> {
  const Valid(this.value);

  final T value;
}

/// A calculation that cannot be completed, with live feedback for the UI.
final class Invalid<T> extends Outcome<T> {
  const Invalid(this.reason, {this.remaining = 0});

  final InvalidReason reason;

  /// `target − sum`: positive means it is **missing**, negative means it is
  /// **in excess**. Units depend on the case: minor units for amounts, basis
  /// points (1/100 of a percent) for percentages.
  final int remaining;

  @override
  String toString() => 'Invalid($reason, remaining: $remaining)';
}
