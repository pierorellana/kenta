import 'package:core_l10n/core_l10n.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:split_engine/split_engine.dart';

import 'expense/expense_form_model.dart';

/// The one formatter of the app. Amounts are always `int` minor units.
const MoneyFormatter moneyFormatter = MoneyFormatter();

/// The currency with [code]; USD if it is somehow unknown.
Currency currencyOf(String code) => currencyByCode(code) ?? usd;

String formatMoney(
  int minor,
  Currency currency, {
  MoneySign sign = MoneySign.auto,
}) => moneyFormatter.format(minor, currency, sign: sign);

/// Colour of an avatar by position in the group: "Tú" is the dark one and the
/// others cycle through the prototype's three light tones.
AvatarTone toneFor(MemberRow member) {
  if (member.isMe) return AvatarTone.me;
  const tones = [AvatarTone.sage, AvatarTone.mint, AvatarTone.blue];
  return tones[(member.position - 1).abs() % tones.length];
}

/// "Tú, Ana y Luis".
String namesLine(KentaStrings s, List<MemberRow> members) {
  final names = [for (final m in members) m.name];
  if (names.length <= 1) return names.join();
  return s.andList(names.sublist(0, names.length - 1).join(', '), names.last);
}

/// "Hoy", "Ayer" or "19 dic".
String dayLabel(KentaStrings s, Locale locale, DateTime day, {DateTime? now}) {
  final today = _midnight(now ?? DateTime.now());
  final date = _midnight(day);
  final diff = today.difference(date).inDays;
  if (diff == 0) return s.today;
  if (diff == 1) return s.yesterdayCapital;
  final text = DateFormat.MMMd(locale.toLanguageTag()).format(date);
  return text.replaceAll('.', '');
}

/// "hoy", "ayer" or "hace 3 días", for phrases like "4 personas · ayer".
String relativeDays(KentaStrings s, DateTime when, {DateTime? now}) {
  final diff = _midnight(now ?? DateTime.now())
      .difference(_midnight(when.toLocal()))
      .inDays;
  if (diff <= 0) return s.todayLower;
  if (diff == 1) return s.yesterday;
  return s.daysAgo(diff);
}

DateTime _midnight(DateTime d) => DateTime(d.year, d.month, d.day);

String categoryName(KentaStrings s, ExpenseCategory category) =>
    switch (category) {
      ExpenseCategory.food => s.categoryFood,
      ExpenseCategory.transport => s.categoryTransport,
      ExpenseCategory.lodging => s.categoryLodging,
      ExpenseCategory.shopping => s.categoryShopping,
      ExpenseCategory.leisure => s.categoryLeisure,
      ExpenseCategory.other => s.categoryOther,
    };

/// Why the expense cannot be saved, in words.
String problemText(KentaStrings s, FormProblem problem) => switch (problem) {
  FormProblem.amount => s.invalidAmountHint,
  FormProblem.rate => s.rateRequiredHint,
  FormProblem.description => s.descriptionRequiredHint,
  FormProblem.payers => s.noPayersHint,
  FormProblem.payersSum => s.payersMismatchHint,
  FormProblem.participants => s.noParticipantsHint,
  FormProblem.splitSum => s.splitMismatchHint,
  FormProblem.shares => s.noSharesHint,
  FormProblem.negative => s.negativeValueHint,
};
