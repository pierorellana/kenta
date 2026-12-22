import 'package:meta/meta.dart';

import 'balances.dart';

/// A suggested payment: [fromMemberId] pays [amountMinor] to [toMemberId].
@immutable
class Transfer {
  const Transfer(this.fromMemberId, this.toMemberId, this.amountMinor);

  final String fromMemberId;
  final String toMemberId;
  final int amountMinor;

  @override
  bool operator ==(Object other) =>
      other is Transfer &&
      other.fromMemberId == fromMemberId &&
      other.toMemberId == toMemberId &&
      other.amountMinor == amountMinor;

  @override
  int get hashCode => Object.hash(fromMemberId, toMemberId, amountMinor);

  @override
  String toString() => 'Transfer($fromMemberId -> $toMemberId: $amountMinor)';
}

/// Greedy settlement: pairs the biggest creditor with the biggest debtor until
/// everybody is at zero. Produces at most `n − 1` transfers for `n` members
/// with a non-zero balance.
///
/// It is **deterministic**: members with equal balances are ordered by their
/// position in [memberOrder] (defaults to the iteration order of [balances],
/// which must then be group order). Dart's `sort` is not stable, so the
/// position is part of every comparison.
///
/// Throws [InvariantViolation] if the balances do not add up to 0 and
/// [ArgumentError] if [memberOrder] does not match the keys of [balances].
List<Transfer> settle(Map<String, int> balances, {List<String>? memberOrder}) {
  final order = memberOrder ?? balances.keys.toList();
  final position = <String, int>{
    for (var i = 0; i < order.length; i++) order[i]: i,
  };
  if (position.length != order.length ||
      position.length != balances.length ||
      !balances.keys.every(position.containsKey)) {
    throw ArgumentError.value(
      memberOrder,
      'memberOrder',
      'must list each member of balances exactly once',
    );
  }
  final total = balances.values.fold<int>(0, (acc, v) => acc + v);
  if (total != 0) {
    throw InvariantViolation('Balances add up to $total instead of 0');
  }

  int byPosition(MapEntry<String, int> a, MapEntry<String, int> b) =>
      position[a.key]!.compareTo(position[b.key]!);

  final creditors = balances.entries.where((e) => e.value > 0).toList()
    ..sort((a, b) {
      final byAmount = b.value.compareTo(a.value);
      return byAmount != 0 ? byAmount : byPosition(a, b);
    });
  final debtors = balances.entries.where((e) => e.value < 0).toList()
    ..sort((a, b) {
      final byAmount = a.value.compareTo(b.value);
      return byAmount != 0 ? byAmount : byPosition(a, b);
    });

  final transfers = <Transfer>[];
  var i = 0;
  var j = 0;
  var credit = creditors.isEmpty ? 0 : creditors[0].value;
  var debt = debtors.isEmpty ? 0 : -debtors[0].value;
  while (i < creditors.length && j < debtors.length) {
    final pay = credit < debt ? credit : debt;
    transfers.add(Transfer(debtors[j].key, creditors[i].key, pay));
    credit -= pay;
    debt -= pay;
    if (credit == 0 && ++i < creditors.length) credit = creditors[i].value;
    if (debt == 0 && ++j < debtors.length) debt = -debtors[j].value;
  }
  return transfers;
}
