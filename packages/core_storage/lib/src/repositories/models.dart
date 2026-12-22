import 'package:meta/meta.dart';
import 'package:split_engine/split_engine.dart';

import '../categories.dart';
import '../database/kenta_database.dart';

/// An expense with its payers and shares, as stored.
@immutable
class ExpenseDetail {
  const ExpenseDetail({
    required this.expense,
    required this.payers,
    required this.shares,
  });

  final ExpenseRow expense;
  final List<ExpensePayerRow> payers;
  final List<ExpenseShareRow> shares;

  ExpenseCategory get category => ExpenseCategory.fromName(expense.category);
}

/// What the UI hands over to save an expense. The numbers come from
/// `calculateExpense`; the repository re-checks the invariants anyway.
@immutable
class ExpenseDraft {
  const ExpenseDraft({
    required this.groupId,
    required this.description,
    required this.currency,
    required this.date,
    required this.breakdown,
    this.id,
    this.category = ExpenseCategory.other,
    this.note = '',
    this.receiptPath,
  });

  /// `null` creates a new expense; an existing id edits it.
  final String? id;
  final String groupId;
  final String description;
  final Currency currency;
  final DateTime date;
  final ExpenseCategory category;
  final String note;
  final String? receiptPath;
  final ExpenseBreakdown breakdown;
}

/// A group in the Home list, with what the row needs.
@immutable
class GroupSummary {
  const GroupSummary({
    required this.group,
    required this.memberCount,
    required this.myBalanceMinor,
    required this.lastActivity,
  });

  final GroupRow group;
  final int memberCount;

  /// Balance of "Tú" in the group's base currency (positive = they owe you).
  final int myBalanceMinor;
  final DateTime lastActivity;

  bool get isArchived => group.archivedAt != null;
}

/// Balances and suggested payments of one group.
@immutable
class GroupLedger {
  const GroupLedger({
    required this.group,
    required this.members,
    required this.balances,
    required this.transfers,
    required this.totalSpentBase,
    required this.expenseCount,
    required this.settlements,
  });

  final GroupRow group;

  /// In group order (the order used by every tie-break).
  final List<MemberRow> members;

  /// `memberId -> balance` in the base currency; adds up to exactly 0.
  final Map<String, int> balances;

  /// Suggested payments (at most n − 1) that leave everyone at 0.
  final List<Transfer> transfers;
  final int totalSpentBase;
  final int expenseCount;

  /// Payments already registered (not deleted).
  final List<SettlementRow> settlements;

  MemberRow? get me {
    for (final member in members) {
      if (member.isMe) return member;
    }
    return null;
  }

  int? get myBalanceMinor {
    final id = me?.id;
    return id == null ? null : balances[id];
  }

  MemberRow memberById(String id) => members.firstWhere((m) => m.id == id);
}

/// Thrown when a member cannot be removed because the group's history uses it.
class MemberInUseException implements Exception {
  const MemberInUseException(this.memberId);

  final String memberId;

  @override
  String toString() => 'MemberInUseException($memberId)';
}
