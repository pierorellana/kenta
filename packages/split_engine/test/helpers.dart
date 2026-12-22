import 'package:split_engine/split_engine.dart';

/// Builds `[SplitEntry(id)]` for equal splits.
List<SplitEntry> equalAmong(List<String> ids) =>
    ids.map((id) => SplitEntry(id)).toList();

/// Shares of a successful split as `memberId -> shareMinor`.
Map<String, int> sharesOf(Outcome<List<ShareAmount>> outcome) {
  final valid = outcome as Valid<List<ShareAmount>>;
  return {for (final s in valid.value) s.memberId: s.shareMinor};
}

/// Converts an [ExpenseBreakdown] into what the balance calculation needs.
LedgerExpense toLedger(ExpenseBreakdown b) => LedgerExpense(
  paidBase: {for (final p in b.payers) p.memberId: p.paidBaseMinor},
  shares: {for (final s in b.shares) s.memberId: s.shareMinor},
);

ExpenseBreakdown mustCalculate(Outcome<ExpenseBreakdown> outcome) {
  if (outcome is Valid<ExpenseBreakdown>) return outcome.value;
  throw StateError('expected a valid expense, got $outcome');
}
