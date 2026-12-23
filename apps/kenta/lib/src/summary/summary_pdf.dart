import 'dart:typed_data';

import 'package:core_l10n/core_l10n.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:split_engine/split_engine.dart';

import 'summary_data.dart';

/// The fonts the PDF embeds: Roboto for text and Noto Serif for the title.
/// The built-in PDF fonts only know Latin-1, which cannot draw some currency
/// symbols or names.
class PdfFonts {
  const PdfFonts({
    required this.regular,
    required this.bold,
    required this.display,
  });

  final ByteData regular;
  final ByteData bold;
  final ByteData display;

  static Future<PdfFonts> load() async => PdfFonts(
    regular: await rootBundle.load(
      'packages/core_ui/assets/fonts/Roboto-Regular.ttf',
    ),
    bold: await rootBundle.load(
      'packages/core_ui/assets/fonts/Roboto-Bold.ttf',
    ),
    display: await rootBundle.load(
      'packages/core_ui/assets/fonts/NotoSerif-SemiBold.ttf',
    ),
  );
}

const PdfColor _moss = PdfColor.fromInt(0xFF2B1C33);
const PdfColor _deep = PdfColor.fromInt(0xFF1E1830);
const PdfColor _muted = PdfColor.fromInt(0xFF6B6B70);
const PdfColor _line = PdfColor.fromInt(0xFFE3E3E0);
const PdfColor _positive = PdfColor.fromInt(0xFF2A6F47);
const PdfColor _negative = PdfColor.fromInt(0xFFB3402F);

/// The full summary as a PDF (Pro): the same numbers as the text and the
/// image, plus the list of expenses.
Future<Uint8List> buildSummaryPdf(
  KentaStrings s,
  String localeTag,
  SummaryData data,
  PdfFonts fonts,
) async {
  // The app already loads this; a PDF built on its own (tests) needs it too.
  await initializeDateFormatting(localeTag);
  final regular = pw.Font.ttf(fonts.regular);
  final bold = pw.Font.ttf(fonts.bold);
  final display = pw.Font.ttf(fonts.display);
  final document = pw.Document(
    title: data.groupName,
    creator: 'Kenta',
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
  );

  pw.Widget heading(String text) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 20, bottom: 8),
    child: pw.Text(
      text.toUpperCase(),
      style: pw.TextStyle(
        font: bold,
        fontSize: 10,
        letterSpacing: 1,
        color: _muted,
      ),
    ),
  );

  pw.Widget row(String left, String right, {PdfColor? color}) => pw.Container(
    padding: const pw.EdgeInsets.symmetric(vertical: 6),
    decoration: const pw.BoxDecoration(
      border: pw.Border(bottom: pw.BorderSide(color: _line, width: 0.5)),
    ),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Text(left, style: const pw.TextStyle(fontSize: 11)),
        ),
        pw.SizedBox(width: 12),
        pw.Text(
          right,
          style: pw.TextStyle(font: bold, fontSize: 11, color: color),
        ),
      ],
    ),
  );

  final dateFormat = DateFormat.yMMMd(localeTag);

  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(40, 44, 40, 44),
      footer: (context) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          '${context.pageNumber} / ${context.pagesCount}',
          style: const pw.TextStyle(fontSize: 9, color: _muted),
        ),
      ),
      build: (context) => [
        pw.Text(
          data.groupName,
          style: pw.TextStyle(font: display, fontSize: 24, color: _deep),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          s.summaryTotalLine(
            data.money(data.totalMinor),
            s.peopleCount(data.people.length),
          ),
          style: const pw.TextStyle(fontSize: 12, color: _muted),
        ),
        heading(s.summarySettleHeader),
        if (data.pending.isEmpty)
          pw.Text(s.summaryAllSettled, style: const pw.TextStyle(fontSize: 11))
        else
          for (final t in data.pending)
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                row(
                  '${t.from} → ${t.to}',
                  data.money(t.amountMinor),
                  color: _moss,
                ),
                if (t.toPaymentInfo.isNotEmpty)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(top: 3, bottom: 2),
                    child: pw.Text(
                      s.summaryPayTo(t.to, t.toPaymentInfo),
                      style: const pw.TextStyle(fontSize: 9, color: _muted),
                    ),
                  ),
              ],
            ),
        heading(s.summaryBalancesHeader),
        for (final p in data.people)
          row(
            p.name,
            data.money(p.balanceMinor, sign: MoneySign.always),
            color: p.balanceMinor > 0
                ? _positive
                : p.balanceMinor < 0
                ? _negative
                : null,
          ),
        if (data.done.isNotEmpty) ...[
          heading(s.summaryDoneHeader),
          for (final t in data.done)
            row('${t.from} → ${t.to}', data.money(t.amountMinor)),
        ],
        if (data.expenses.isNotEmpty) ...[
          heading(s.summaryExpensesHeader),
          for (final e in data.expenses)
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(vertical: 6),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: _line, width: 0.5),
                ),
              ),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.SizedBox(
                    width: 64,
                    child: pw.Text(
                      dateFormat.format(e.date),
                      style: const pw.TextStyle(fontSize: 9, color: _muted),
                    ),
                  ),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          e.description,
                          style: const pw.TextStyle(fontSize: 11),
                        ),
                        if (e.paidBy.isNotEmpty)
                          pw.Text(
                            s.paidByName(_names(s, e.paidBy)),
                            style: const pw.TextStyle(
                              fontSize: 9,
                              color: _muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 12),
                  pw.Text(
                    formatMoneyFor(e),
                    style: pw.TextStyle(font: bold, fontSize: 11),
                  ),
                ],
              ),
            ),
        ],
      ],
    ),
  );
  return document.save();
}

String _names(KentaStrings s, List<String> names) => names.length <= 1
    ? names.join()
    : s.andList(names.sublist(0, names.length - 1).join(', '), names.last);

/// An expense amount in its own currency.
String formatMoneyFor(SummaryExpense e) =>
    const MoneyFormatter().format(e.amountMinor, e.currency);
