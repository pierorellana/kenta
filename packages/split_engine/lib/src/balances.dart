import 'package:meta/meta.dart';

/// Thrown when stored data breaks one of the money invariants. It means a bug
/// or corrupted data, never user input.
class InvariantViolation extends StateError {
  InvariantViolation(super.message);
}

/// What an expense contributes to the balances, in the group's base currency.
@immutable
class LedgerExpense {
  const LedgerExpense({required this.paidBase, required this.shares});

  /// `memberId -> paidBaseMinor` (who put money in).
  final Map<String, int> paidBase;

  /// `memberId -> shareMinor` (who consumed it).
  final Map<String, int> shares;
}

/// A real payment between two members, in the base currency.
@immutable
class LedgerSettlement {
  const LedgerSettlement({
    required this.fromMemberId,
    required this.toMemberId,
    required this.amountMinor,
  });

  /// Who sent the money (the one that owed).
  final String fromMemberId;

  /// Who received it.
  final String toMemberId;
  final int amountMinor;
}

/// Net balance of every member, in the base currency.
///
/// ```
/// balance = paid − share + sent − received
/// ```
///
/// Positive means the member is owed money; negative, the member owes.
/// A member who **sends** money to settle a debt moves towards zero from below
/// (`+ sent`), and the one who **receives** it moves towards zero from above
/// (`− received`). The plan's formula writes the settlement signs the other
/// way round, which would make every payment grow the debt; see
/// `docs/decisiones.md`.
///
/// Returns the balances keyed in the order of [memberIds] (group order).
/// Throws [InvariantViolation] if the balances do not sum to exactly 0
/// (invariant 3) and [ArgumentError] for unknown members or negative amounts.
Map<String, int> computeBalances({
  required List<String> memberIds,
  required Iterable<LedgerExpense> expenses,
  Iterable<LedgerSettlement> settlements = const <LedgerSettlement>[],
}) {
  final balances = <String, int>{for (final id in memberIds) id: 0};
  if (balances.length != memberIds.length) {
    throw ArgumentError.value(memberIds, 'memberIds', 'contains duplicates');
  }

  void apply(String memberId, int delta) {
    final current = balances[memberId];
    if (current == null) {
      throw ArgumentError.value(memberId, 'memberId', 'is not in the group');
    }
    balances[memberId] = current + delta;
  }

  for (final expense in expenses) {
    var paidTotal = 0;
    var shareTotal = 0;
    expense.paidBase.forEach((memberId, paid) {
      if (paid < 0) throw ArgumentError.value(paid, 'paidBaseMinor');
      paidTotal += paid;
      apply(memberId, paid);
    });
    expense.shares.forEach((memberId, share) {
      if (share < 0) throw ArgumentError.value(share, 'shareMinor');
      shareTotal += share;
      apply(memberId, -share);
    });
    if (paidTotal != shareTotal) {
      throw InvariantViolation(
        'Expense paid $paidTotal but its shares add up to $shareTotal',
      );
    }
  }

  for (final settlement in settlements) {
    if (settlement.amountMinor < 0) {
      throw ArgumentError.value(settlement.amountMinor, 'amountMinor');
    }
    apply(settlement.fromMemberId, settlement.amountMinor);
    apply(settlement.toMemberId, -settlement.amountMinor);
  }

  final total = balances.values.fold<int>(0, (acc, v) => acc + v);
  if (total != 0) {
    throw InvariantViolation('Balances add up to $total instead of 0');
  }
  return balances;
}
