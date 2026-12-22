import 'package:meta/meta.dart';

import 'allocation.dart';
import 'outcome.dart';
import 'split.dart';

/// What one payer put in, in the expense's own currency.
@immutable
class PayerEntry {
  const PayerEntry(this.memberId, this.paidMinor);

  final String memberId;
  final int paidMinor;

  @override
  bool operator ==(Object other) =>
      other is PayerEntry &&
      other.memberId == memberId &&
      other.paidMinor == paidMinor;

  @override
  int get hashCode => Object.hash(memberId, paidMinor);

  @override
  String toString() => 'PayerEntry($memberId, $paidMinor)';
}

/// One payer with the amount in expense currency and in the base currency.
@immutable
class PayerAmount {
  const PayerAmount(this.memberId, this.paidMinor, this.paidBaseMinor);

  final String memberId;
  final int paidMinor;

  /// Derived: [paidMinor] converted to the base currency. The values of all
  /// payers add up to the expense's `amountBaseMinor`.
  final int paidBaseMinor;

  @override
  bool operator ==(Object other) =>
      other is PayerAmount &&
      other.memberId == memberId &&
      other.paidMinor == paidMinor &&
      other.paidBaseMinor == paidBaseMinor;

  @override
  int get hashCode => Object.hash(memberId, paidMinor, paidBaseMinor);

  @override
  String toString() =>
      'PayerAmount($memberId, $paidMinor, base=$paidBaseMinor)';
}

/// Validates the payers of an expense and converts what each paid to the base
/// currency.
///
/// Invariant 1: `sum(paidMinor) == amountMinor`. The base amounts are
/// distributed with the largest-remainder method over [amountBaseMinor], so
/// they add up to it exactly. [payers] must be in group order.
Outcome<List<PayerAmount>> allocatePayers({
  required int amountMinor,
  required List<PayerEntry> payers,
  int? amountBaseMinor,
}) {
  final baseMinor = amountBaseMinor ?? amountMinor;
  if (amountMinor <= 0 || baseMinor <= 0) {
    return const Invalid(InvalidReason.invalidAmount);
  }
  if (payers.isEmpty) {
    return const Invalid(InvalidReason.noPayers);
  }
  ensureUniqueMembers(payers.map((p) => p.memberId));
  if (payers.any((p) => p.paidMinor < 0)) {
    return const Invalid(InvalidReason.negativeValue);
  }
  final sum = payers.fold<int>(0, (acc, p) => acc + p.paidMinor);
  if (sum != amountMinor) {
    return Invalid(
      InvalidReason.payersSumMismatch,
      remaining: amountMinor - sum,
    );
  }
  final base = allocateLargestRemainder(
    baseMinor,
    payers.map((p) => p.paidMinor).toList(),
  );
  return Valid(
    List<PayerAmount>.generate(
      payers.length,
      (i) => PayerAmount(payers[i].memberId, payers[i].paidMinor, base[i]),
      growable: false,
    ),
  );
}
