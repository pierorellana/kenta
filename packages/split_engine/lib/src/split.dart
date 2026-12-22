import 'package:meta/meta.dart';

import 'allocation.dart';
import 'outcome.dart';

/// How an expense is divided among its participants.
enum SplitType { equal, exact, percent, shares }

/// Total of a percentage split, in basis points (1/100 of a percent).
/// `33.33%` is stored as `3333`; 100% is `10000`.
const int kPercentTotal = 10000;

/// One participant of a split.
///
/// [weight] depends on the [SplitType]:
/// * `equal`: ignored (stored as 1).
/// * `exact`: the amount for this person, in minor units of the expense
///   currency.
/// * `percent`: basis points (`3333` = 33.33%).
/// * `shares`: number of parts (`2` in a 2:1:1 split).
@immutable
class SplitEntry {
  const SplitEntry(this.memberId, [this.weight = 1]);

  final String memberId;
  final int weight;

  @override
  bool operator ==(Object other) =>
      other is SplitEntry &&
      other.memberId == memberId &&
      other.weight == weight;

  @override
  int get hashCode => Object.hash(memberId, weight);

  @override
  String toString() => 'SplitEntry($memberId, $weight)';
}

/// The computed part of one participant, in the group's base currency.
@immutable
class ShareAmount {
  const ShareAmount(this.memberId, this.shareMinor, this.weight);

  final String memberId;
  final int shareMinor;

  /// Percentage (basis points) or parts, as stored in `ExpenseShare.weight`.
  final int weight;

  @override
  bool operator ==(Object other) =>
      other is ShareAmount &&
      other.memberId == memberId &&
      other.shareMinor == shareMinor &&
      other.weight == weight;

  @override
  int get hashCode => Object.hash(memberId, shareMinor, weight);

  @override
  String toString() => 'ShareAmount($memberId, $shareMinor, w=$weight)';
}

/// Divides an expense among [entries] with the largest-remainder method.
///
/// * [amountMinor] is the expense amount in its own currency. For `exact`
///   the entered amounts must add up to it.
/// * [amountBaseMinor] is the amount already converted to the base currency
///   (defaults to [amountMinor] when both currencies are the same). The shares
///   always add up to this value, which is invariant 2.
/// * [entries] must be in **group order**: that order breaks ties, so the
///   result is deterministic.
///
/// Returns [Invalid] (with how much is missing or in excess) instead of
/// throwing for anything the user can type. Throws [ArgumentError] only for
/// programming errors (duplicate members).
Outcome<List<ShareAmount>> splitExpense({
  required int amountMinor,
  required SplitType type,
  required List<SplitEntry> entries,
  int? amountBaseMinor,
}) {
  final baseMinor = amountBaseMinor ?? amountMinor;
  if (amountMinor <= 0 || baseMinor <= 0) {
    return const Invalid(InvalidReason.invalidAmount);
  }
  if (entries.isEmpty) {
    return const Invalid(InvalidReason.noParticipants);
  }
  _ensureUnique(entries.map((e) => e.memberId));

  switch (type) {
    case SplitType.equal:
      final parts = allocateLargestRemainder(
        baseMinor,
        List<int>.filled(entries.length, 1),
      );
      return Valid(_build(entries, parts, (_) => 1));

    case SplitType.exact:
      if (entries.any((e) => e.weight < 0)) {
        return const Invalid(InvalidReason.negativeValue);
      }
      final sum = entries.fold<int>(0, (acc, e) => acc + e.weight);
      if (sum != amountMinor) {
        return Invalid(
          InvalidReason.splitSumMismatch,
          remaining: amountMinor - sum,
        );
      }
      // Same currency: the weights equal the amounts, so the parts are exactly
      // what the user typed. Different currency: the base amount is divided in
      // proportion to what was typed, rounding only once.
      final parts = allocateLargestRemainder(
        baseMinor,
        entries.map((e) => e.weight).toList(),
      );
      return Valid(_build(entries, parts, (i) => entries[i].weight));

    case SplitType.percent:
      if (entries.any((e) => e.weight < 0)) {
        return const Invalid(InvalidReason.negativeValue);
      }
      final sum = entries.fold<int>(0, (acc, e) => acc + e.weight);
      if (sum != kPercentTotal) {
        return Invalid(
          InvalidReason.splitSumMismatch,
          remaining: kPercentTotal - sum,
        );
      }
      final parts = allocateLargestRemainder(
        baseMinor,
        entries.map((e) => e.weight).toList(),
      );
      return Valid(_build(entries, parts, (i) => entries[i].weight));

    case SplitType.shares:
      if (entries.any((e) => e.weight < 0)) {
        return const Invalid(InvalidReason.negativeValue);
      }
      final sum = entries.fold<int>(0, (acc, e) => acc + e.weight);
      if (sum <= 0) {
        return const Invalid(InvalidReason.noShares);
      }
      final parts = allocateLargestRemainder(
        baseMinor,
        entries.map((e) => e.weight).toList(),
      );
      return Valid(_build(entries, parts, (i) => entries[i].weight));
  }
}

List<ShareAmount> _build(
  List<SplitEntry> entries,
  List<int> parts,
  int Function(int index) weightOf,
) {
  return List<ShareAmount>.generate(
    entries.length,
    (i) => ShareAmount(entries[i].memberId, parts[i], weightOf(i)),
    growable: false,
  );
}

void _ensureUnique(Iterable<String> ids) {
  final seen = <String>{};
  for (final id in ids) {
    if (!seen.add(id)) {
      throw ArgumentError.value(id, 'memberId', 'appears more than once');
    }
  }
}

/// Exposed for [calculateExpense] and tests.
void ensureUniqueMembers(Iterable<String> ids) => _ensureUnique(ids);
