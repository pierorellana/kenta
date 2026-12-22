import 'package:core_l10n/core_l10n.dart';
import 'package:split_engine/split_engine.dart';

import 'summary_data.dart';

/// The summary as plain text, ready for WhatsApp or any message app.
///
/// [watermark] adds the "Hecho con Kenta" line of the free plan.
String buildSummaryText(
  KentaStrings s,
  SummaryData data, {
  required bool watermark,
}) {
  final out = StringBuffer()
    ..writeln(data.groupName)
    ..writeln(
      s.summaryTotalLine(
        data.money(data.totalMinor),
        s.peopleCount(data.people.length),
      ),
    )
    ..writeln();

  if (data.pending.isEmpty) {
    out.writeln(s.summaryAllSettled);
  } else {
    out.writeln(s.summarySettleHeader);
    for (final t in data.pending) {
      out.writeln(
        '• ${s.summaryTransferLine(t.from, t.to, data.money(t.amountMinor))}',
      );
      if (t.toPaymentInfo.isNotEmpty) {
        out.writeln('  ${s.summaryPayTo(t.to, t.toPaymentInfo)}');
      }
    }
  }

  out
    ..writeln()
    ..writeln(s.summaryBalancesHeader);
  for (final p in data.people) {
    out.writeln(
      '${p.name}: ${data.money(p.balanceMinor, sign: MoneySign.always)}',
    );
  }

  if (data.done.isNotEmpty) {
    out
      ..writeln()
      ..writeln(s.summaryDoneHeader);
    for (final t in data.done) {
      out.writeln(
        '• ${s.summaryTransferLine(t.from, t.to, data.money(t.amountMinor))}',
      );
    }
  }

  if (watermark) {
    out
      ..writeln()
      ..write(
        kStoreLink.isEmpty
            ? s.madeWithKenta
            : '${s.madeWithKenta} · $kStoreLink',
      );
  }
  return out.toString().trimRight();
}
