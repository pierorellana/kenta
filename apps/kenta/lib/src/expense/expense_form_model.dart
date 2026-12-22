import 'package:core_storage/core_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:split_engine/split_engine.dart';

/// Why the expense form cannot be saved yet, in the order the user should fix
/// things. Null means it can be saved.
enum FormProblem {
  amount,
  description,
  payers,
  payersSum,
  participants,
  splitSum,
  shares,
  negative,
}

/// The state of the "Nuevo gasto" form, with no widgets.
///
/// It holds what the user typed as text, turns it into integers with
/// `parseMinor`, and asks `calculateExpense` for the breakdown. Nothing here
/// touches `double`. Members are in group order, which is the order every
/// tie-break uses.
class ExpenseFormModel extends ChangeNotifier {
  ExpenseFormModel({
    required this.members,
    required this.currency,
    DateTime? now,
    ExpenseDetail? editing,
  }) : assert(members.isNotEmpty, 'a group always has members'),
       date = _day(now ?? DateTime.now()) {
    final me = members.where((m) => m.isMe);
    payerIds = {(me.isEmpty ? members.first : me.first).id};
    participantIds = {for (final m in members) m.id};
    if (editing != null) _load(editing);
  }

  /// In group order.
  final List<MemberRow> members;
  final Currency currency;

  String description = '';
  String amountText = '';
  String note = '';
  DateTime date;
  ExpenseCategory category = ExpenseCategory.other;

  /// Who paid. With one payer they paid everything; with several, each one's
  /// amount is in [payerAmountText].
  late Set<String> payerIds;
  final Map<String, String> payerAmountText = {};

  SplitType splitType = SplitType.equal;
  late Set<String> participantIds;

  /// What the user typed per person for each non-equal split type.
  final Map<SplitType, Map<String, String>> weightText = {
    SplitType.exact: {},
    SplitType.percent: {},
    SplitType.shares: {},
  };

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  void _load(ExpenseDetail detail) {
    final e = detail.expense;
    description = e.description;
    amountText = minorToPlainText(e.amountMinor, currency.decimals);
    note = e.note;
    date = _day(e.date.toLocal());
    category = detail.category;
    payerIds = {for (final p in detail.payers) p.memberId};
    if (detail.payers.length > 1) {
      for (final p in detail.payers) {
        payerAmountText[p.memberId] = minorToPlainText(
          p.paidMinor,
          currency.decimals,
        );
      }
    }
    if (detail.shares.isNotEmpty) {
      splitType = detail.shares.first.splitType;
      participantIds = {for (final s in detail.shares) s.memberId};
      final texts = weightText[splitType];
      if (texts != null) {
        for (final s in detail.shares) {
          texts[s.memberId] = switch (splitType) {
            SplitType.exact => minorToPlainText(s.weight, currency.decimals),
            SplitType.percent => minorToPlainText(s.weight, 2),
            _ => s.weight.toString(),
          };
        }
      }
    }
  }

  // ---- changes ----------------------------------------------------------

  void setAmountText(String value) {
    amountText = value;
    notifyListeners();
  }

  void setDescription(String value) {
    description = value;
    notifyListeners();
  }

  void setNote(String value) {
    note = value;
    notifyListeners();
  }

  void setDate(DateTime value) {
    date = _day(value);
    notifyListeners();
  }

  void setCategory(ExpenseCategory value) {
    category = value;
    notifyListeners();
  }

  /// Chooses a single payer.
  void setSinglePayer(String memberId) {
    payerIds = {memberId};
    payerAmountText.clear();
    notifyListeners();
  }

  /// Ticks or unticks a payer. Never leaves the set empty.
  void togglePayer(String memberId, {required bool paid}) {
    final next = {...payerIds};
    paid ? next.add(memberId) : next.remove(memberId);
    if (next.isEmpty) return;
    payerIds = next;
    if (payerIds.length == 1) payerAmountText.clear();
    notifyListeners();
  }

  void setPayerAmountText(String memberId, String value) {
    payerAmountText[memberId] = value;
    notifyListeners();
  }

  void setSplitType(SplitType type) {
    splitType = type;
    _seed(type);
    notifyListeners();
  }

  void toggleParticipant(String memberId, {required bool included}) {
    included ? participantIds.add(memberId) : participantIds.remove(memberId);
    notifyListeners();
  }

  void setWeightText(String memberId, String value) {
    weightText[splitType]?[memberId] = value;
    notifyListeners();
  }

  /// First visit to a non-equal tab: start from the equal split, so the user
  /// only edits what differs.
  void _seed(SplitType type) {
    final texts = weightText[type];
    if (texts == null || texts.isNotEmpty) return;
    final ids = [
      for (final m in members)
        if (participantIds.contains(m.id)) m.id,
    ];
    if (ids.isEmpty) return;
    switch (type) {
      case SplitType.shares:
        for (final id in ids) {
          texts[id] = '1';
        }
      case SplitType.percent:
        final parts = allocateLargestRemainder(
          kPercentTotal,
          List<int>.filled(ids.length, 1),
        );
        for (var i = 0; i < ids.length; i++) {
          texts[ids[i]] = minorToPlainText(parts[i], 2);
        }
      case SplitType.exact:
        final total = amountMinor;
        if (total == null || total <= 0) return;
        final parts = allocateLargestRemainder(
          total,
          List<int>.filled(ids.length, 1),
        );
        for (var i = 0; i < ids.length; i++) {
          texts[ids[i]] = minorToPlainText(parts[i], currency.decimals);
        }
      case SplitType.equal:
        break;
    }
  }

  // ---- derived values ---------------------------------------------------

  /// The typed amount in minor units, or null if it is empty or malformed.
  int? get amountMinor => parseMinor(amountText, currency.decimals);

  bool get hasSeveralPayers => payerIds.length > 1;

  /// Members that paid, in group order.
  List<MemberRow> get payers => [
    for (final m in members)
      if (payerIds.contains(m.id)) m,
  ];

  /// What each payer put in. With one payer, the whole amount.
  List<PayerEntry> get payerEntries {
    final total = amountMinor ?? 0;
    final list = payers;
    if (list.length == 1) return [PayerEntry(list.first.id, total)];
    return [
      for (final m in list)
        if ((parseMinor(payerAmountText[m.id] ?? '', currency.decimals) ?? 0) >
            0)
          PayerEntry(
            m.id,
            parseMinor(payerAmountText[m.id]!, currency.decimals)!,
          ),
    ];
  }

  /// Parsed value of a member's typed split weight (0 when empty or wrong).
  int weightOf(String memberId) {
    final text = weightText[splitType]?[memberId] ?? '';
    final value = switch (splitType) {
      SplitType.exact => parseMinor(text, currency.decimals),
      SplitType.percent => parseMinor(text, 2),
      SplitType.shares => parseMinor(text, 0),
      SplitType.equal => 1,
    };
    return value ?? 0;
  }

  /// Entries for the engine, in group order.
  List<SplitEntry> get splitEntries {
    if (splitType == SplitType.equal) {
      return [
        for (final m in members)
          if (participantIds.contains(m.id)) SplitEntry(m.id),
      ];
    }
    return [
      for (final m in members)
        if (weightOf(m.id) > 0) SplitEntry(m.id, weightOf(m.id)),
    ];
  }

  /// The engine's verdict on the current input.
  Outcome<ExpenseBreakdown> get outcome => calculateExpense(
    amountMinor: amountMinor ?? 0,
    currency: currency,
    baseCurrency: currency,
    payers: payerEntries,
    splitType: splitType,
    entries: splitEntries,
  );

  /// How much is still missing (positive) or too much (negative) in the
  /// payers' amounts. Null when the amount itself is not valid yet.
  int? get payersRemaining {
    final total = amountMinor;
    if (total == null || total <= 0) return null;
    final paid = payerEntries.fold<int>(0, (a, p) => a + p.paidMinor);
    return total - paid;
  }

  /// How much of the split target is missing (positive) or over (negative):
  /// minor units for exact, basis points for percent. Null for the other
  /// types or while the amount is invalid.
  int? get splitRemaining {
    final target = switch (splitType) {
      SplitType.exact => amountMinor,
      SplitType.percent => kPercentTotal,
      _ => null,
    };
    if (target == null || target <= 0) return null;
    final sum = [for (final m in members) weightOf(m.id)]
        .fold<int>(0, (a, b) => a + b);
    return target - sum;
  }

  /// The first thing that stops the user from saving, or null.
  FormProblem? get problem {
    final total = amountMinor;
    if (total == null || total <= 0) return FormProblem.amount;
    if (description.trim().isEmpty) return FormProblem.description;
    final result = outcome;
    if (result is Valid<ExpenseBreakdown>) return null;
    return switch ((result as Invalid<ExpenseBreakdown>).reason) {
      InvalidReason.invalidAmount ||
      InvalidReason.invalidRate => FormProblem.amount,
      InvalidReason.noPayers => FormProblem.payers,
      InvalidReason.payersSumMismatch => FormProblem.payersSum,
      InvalidReason.noParticipants => FormProblem.participants,
      InvalidReason.splitSumMismatch => FormProblem.splitSum,
      InvalidReason.noShares => FormProblem.shares,
      InvalidReason.negativeValue => FormProblem.negative,
    };
  }

  bool get canSave => problem == null;

  /// What the amount per person would be if saved now, for the live preview in
  /// the split list. Empty when the input is not valid yet.
  Map<String, int> get previewShares {
    final result = outcome;
    if (result is Valid<ExpenseBreakdown>) {
      return {for (final s in result.value.shares) s.memberId: s.shareMinor};
    }
    // Equal split is still previewable while payers are incomplete.
    final total = amountMinor;
    if (splitType == SplitType.equal && total != null && total > 0) {
      final entries = splitEntries;
      if (entries.isEmpty) return const {};
      final parts = allocateLargestRemainder(
        total,
        List<int>.filled(entries.length, 1),
      );
      return {
        for (var i = 0; i < entries.length; i++) entries[i].memberId: parts[i],
      };
    }
    return const {};
  }

  /// The draft to save, or null if the form is not valid.
  ExpenseDraft? toDraft(String groupId, {String? id, String? receiptPath}) {
    if (problem != null) return null;
    final breakdown = (outcome as Valid<ExpenseBreakdown>).value;
    return ExpenseDraft(
      id: id,
      groupId: groupId,
      description: description.trim(),
      currency: currency,
      date: date,
      category: category,
      note: note.trim(),
      receiptPath: receiptPath,
      breakdown: breakdown,
    );
  }
}
