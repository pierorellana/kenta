import 'package:meta/meta.dart';

import 'money/currency.dart';
import 'money/rate.dart';
import 'outcome.dart';
import 'payers.dart';
import 'split.dart';

/// Everything derived from one expense, ready to be stored.
@immutable
class ExpenseBreakdown {
  const ExpenseBreakdown({
    required this.amountMinor,
    required this.amountBaseMinor,
    required this.rateScaled,
    required this.splitType,
    required this.payers,
    required this.shares,
  });

  /// Amount in the expense currency.
  final int amountMinor;

  /// Amount converted to the group's base currency (rounded once).
  final int amountBaseMinor;

  /// Rate stored in the expense, scaled by [kRateScale]. Exactly [kRateScale]
  /// when the expense currency is the base currency.
  final int rateScaled;

  final SplitType splitType;
  final List<PayerAmount> payers;
  final List<ShareAmount> shares;
}

/// Runs the whole pipeline for one expense:
/// convert to the base currency (once), validate payers (invariant 1) and
/// split (invariant 2).
///
/// [payers] and [entries] must be in group order.
Outcome<ExpenseBreakdown> calculateExpense({
  required int amountMinor,
  required Currency currency,
  required Currency baseCurrency,
  required List<PayerEntry> payers,
  required SplitType splitType,
  required List<SplitEntry> entries,
  int rateScaled = kRateScale,
}) {
  if (amountMinor <= 0) {
    return const Invalid(InvalidReason.invalidAmount);
  }

  final sameCurrency = currency.code == baseCurrency.code;
  final effectiveRate = sameCurrency ? kRateScale : rateScaled;
  if (effectiveRate <= 0) {
    return const Invalid(InvalidReason.invalidRate);
  }
  final amountBaseMinor = sameCurrency
      ? amountMinor
      : convertToBase(
          amountMinor: amountMinor,
          rateScaled: effectiveRate,
          fromDecimals: currency.decimals,
          toDecimals: baseCurrency.decimals,
        );
  if (amountBaseMinor <= 0) {
    // The amount is so small in the base currency that it rounds to nothing.
    return const Invalid(InvalidReason.invalidAmount);
  }

  final paid = allocatePayers(
    amountMinor: amountMinor,
    amountBaseMinor: amountBaseMinor,
    payers: payers,
  );
  if (paid is Invalid<List<PayerAmount>>) {
    return Invalid(paid.reason, remaining: paid.remaining);
  }

  final split = splitExpense(
    amountMinor: amountMinor,
    amountBaseMinor: amountBaseMinor,
    type: splitType,
    entries: entries,
  );
  if (split is Invalid<List<ShareAmount>>) {
    return Invalid(split.reason, remaining: split.remaining);
  }

  return Valid(
    ExpenseBreakdown(
      amountMinor: amountMinor,
      amountBaseMinor: amountBaseMinor,
      rateScaled: effectiveRate,
      splitType: splitType,
      payers: (paid as Valid<List<PayerAmount>>).value,
      shares: (split as Valid<List<ShareAmount>>).value,
    ),
  );
}
