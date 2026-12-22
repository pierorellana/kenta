import 'package:core_storage/core_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:split_engine/split_engine.dart';

/// Why the expense form cannot be saved yet, in the order the user should fix
/// things. Null means it can be saved.
enum FormProblem {
  amount,
  rate,
  description,
  payers,
  payersSum,
  participants,
  splitSum,
  shares,
  negative,
}

/// The biggest amount (in the group's minor units) an expense can have once
/// converted: 10 billion. Anything above is a mistyped rate.
const int kMaxBaseMinor = 1000000000000;

/// The state of the "Nuevo gasto" form, with no widgets.
///
/// It holds what the user typed as text, turns it into integers with
/// `parseMinor`, and asks `calculateExpense` for the breakdown. Nothing here
/// touches `double`. Members are in group order, which is the order every
/// tie-break uses.
class ExpenseFormModel extends ChangeNotifier {
  ExpenseFormModel({
    required this.members,
    required this.baseCurrency,
    DateTime? now,
    ExpenseDetail? editing,
  }) : assert(members.isNotEmpty, 'a group always has members'),
       currency = baseCurrency,
       date = _day(now ?? DateTime.now()) {
    final me = members.where((m) => m.isMe);
    payerIds = {(me.isEmpty ? members.first : me.first).id};
    participantIds = {for (final m in members) m.id};
    if (editing != null) _load(editing);
  }

  /// In group order.
  final List<MemberRow> members;

  /// The group's currency: every balance is kept in it.
  final Currency baseCurrency;

  /// The currency of this expense. Everything the user types (amount, what
  /// each payer put in, exact shares) is in this currency. Different from
  /// [baseCurrency] only with Pro; then [rateText] says how to convert.
  Currency currency;

  /// What the user typed as "1 [currency] equals ... [baseCurrency]".
  String rateText = '';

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
    currency = currencyByCode(e.currency) ?? baseCurrency;
    if (isForeign) rateText = _trimRate(minorToPlainText(e.rateToBase, 6));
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

  /// Changes the expense currency. What was typed in the old one cannot be
  /// reused as is (different decimals), so only the amount is kept, cut to the
  /// new decimals; payer amounts and exact shares start over.
  void setCurrency(Currency value) {
    if (value.code == currency.code) return;
    currency = value;
    // A rate belongs to one currency: never carry it over to another.
    rateText = '';
    final dot = amountText.indexOf(RegExp('[.,]'));
    if (dot >= 0) {
      final end = dot + 1 + currency.decimals;
      amountText = currency.decimals == 0
          ? amountText.substring(0, dot)
          : amountText.substring(0, end.clamp(0, amountText.length));
    }
    payerAmountText.clear();
    weightText[SplitType.exact]!.clear();
    notifyListeners();
  }

  void setRateText(String value) {
    rateText = value;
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

  /// The expense is in another currency than the group's.
  bool get isForeign => currency.code != baseCurrency.code;

  /// The typed rate scaled by [kRateScale] (so `1.0850` is `1085000`), or
  /// null if it is empty or malformed. Exactly [kRateScale] in the group's
  /// own currency.
  int? get rateScaled => isForeign ? parseMinor(rateText, 6) : kRateScale;

  /// The amount in the group's currency, or null while it cannot be known.
  int? get amountBaseMinor {
    final total = amountMinor;
    if (total == null || total <= 0) return null;
    if (!isForeign) return total;
    final rate = rateScaled;
    if (rate == null || rate <= 0) return null;
    final base = convertToBase(
      amountMinor: total,
      rateScaled: rate,
      fromDecimals: currency.decimals,
      toDecimals: baseCurrency.decimals,
    );
    return base > 0 ? base : null;
  }

  static String _trimRate(String text) {
    if (!text.contains('.')) return text;
    final trimmed = text.replaceFirst(RegExp(r'0+$'), '');
    return trimmed.endsWith('.')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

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
    baseCurrency: baseCurrency,
    payers: payerEntries,
    splitType: splitType,
    entries: splitEntries,
    rateScaled: rateScaled ?? 0,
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
    if (isForeign && (rateScaled ?? 0) <= 0) return FormProblem.rate;
    // A rate that turns the amount into something absurd is a typo.
    if (isForeign && (amountBaseMinor ?? 0) > kMaxBaseMinor) {
      return FormProblem.rate;
    }
    if (description.trim().isEmpty) return FormProblem.description;
    final result = outcome;
    if (result is Valid<ExpenseBreakdown>) return null;
    return switch ((result as Invalid<ExpenseBreakdown>).reason) {
      InvalidReason.invalidAmount => FormProblem.amount,
      InvalidReason.invalidRate => FormProblem.rate,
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
  /// the split list, **in the group's currency**. Empty when the input is not
  /// valid yet.
  Map<String, int> get previewShares {
    final result = outcome;
    if (result is Valid<ExpenseBreakdown>) {
      return {for (final s in result.value.shares) s.memberId: s.shareMinor};
    }
    // Equal split is still previewable while payers are incomplete.
    final total = amountBaseMinor;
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
