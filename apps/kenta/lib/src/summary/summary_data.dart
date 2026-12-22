import 'package:core_storage/core_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:split_engine/split_engine.dart';

import '../format.dart';

/// Where "Hecho con Kenta" should point. The store listings do not exist yet,
/// so for now the line carries only the name.
// TODO(enlace-tienda): put the store link here once the app is published.
const String kStoreLink = '';

@immutable
class SummaryPerson {
  const SummaryPerson({required this.name, required this.balanceMinor});

  final String name;
  final int balanceMinor;
}

@immutable
class SummaryTransfer {
  const SummaryTransfer({
    required this.from,
    required this.to,
    required this.amountMinor,
    this.toPaymentInfo = '',
  });

  final String from;
  final String to;
  final int amountMinor;

  /// How to pay [to] (bank and number, or an alias). Empty when not set or
  /// when an earlier payment to the same person already said it.
  final String toPaymentInfo;
}

@immutable
class SummaryExpense {
  const SummaryExpense({
    required this.date,
    required this.description,
    required this.amountMinor,
    required this.currency,
    required this.paidBy,
  });

  final DateTime date;
  final String description;
  final int amountMinor;
  final Currency currency;
  final List<String> paidBy;
}

/// Everything the shared summary says about a group, already resolved to
/// names and minor units. Text, image and PDF are all drawn from this, so
/// they can never disagree.
@immutable
class SummaryData {
  const SummaryData({
    required this.groupName,
    required this.currency,
    required this.totalMinor,
    required this.people,
    required this.pending,
    required this.done,
    required this.expenses,
  });

  /// Builds it from the ledger (balances, suggested and registered payments)
  /// and the group's expenses (newest first, as the list shows them).
  factory SummaryData.from(GroupLedger ledger, List<ExpenseDetail> expenses) {
    String name(String id) => ledger.memberById(id).name;
    final byId = {for (final m in ledger.members) m.id: m};
    // How to pay someone is said once, under the first payment to them.
    final infoShown = <String>{};
    String infoFor(String memberId) => infoShown.add(memberId)
        ? (byId[memberId]?.paymentInfo ?? '').trim()
        : '';
    return SummaryData(
      groupName: ledger.group.name,
      currency: currencyOf(ledger.group.baseCurrency),
      totalMinor: ledger.totalSpentBase,
      people: [
        for (final m in ledger.members)
          SummaryPerson(name: m.name, balanceMinor: ledger.balances[m.id] ?? 0),
      ],
      pending: [
        for (final t in ledger.transfers)
          SummaryTransfer(
            from: name(t.fromMemberId),
            to: name(t.toMemberId),
            amountMinor: t.amountMinor,
            toPaymentInfo: infoFor(t.toMemberId),
          ),
      ],
      done: [
        for (final p in ledger.settlements)
          SummaryTransfer(
            from: name(p.fromMemberId),
            to: name(p.toMemberId),
            amountMinor: p.amountMinor,
          ),
      ],
      expenses: [
        for (final e in expenses)
          SummaryExpense(
            date: e.expense.date.toLocal(),
            description: e.expense.description,
            amountMinor: e.expense.amountMinor,
            currency: currencyOf(e.expense.currency),
            paidBy: [
              for (final m in ledger.members)
                if (e.payers.any((p) => p.memberId == m.id)) m.name,
            ],
          ),
      ],
    );
  }

  final String groupName;
  final Currency currency;
  final int totalMinor;
  final List<SummaryPerson> people;
  final List<SummaryTransfer> pending;
  final List<SummaryTransfer> done;
  final List<SummaryExpense> expenses;

  String money(int minor, {MoneySign sign = MoneySign.auto}) =>
      formatMoney(minor, currency, sign: sign);
}
