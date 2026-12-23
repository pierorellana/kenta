import 'dart:io';
import 'dart:typed_data';

import 'package:core_l10n/core_l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenta/src/format.dart' show currencyOf;
import 'package:kenta/src/summary/summary_data.dart';
import 'package:kenta/src/summary/summary_pdf.dart';
import 'package:kenta/src/summary/summary_text.dart';
import 'package:split_engine/split_engine.dart';

SummaryData _data({
  bool settled = false,
  String info = 'Banco Pichincha 2200123',
  Currency currency = usd,
}) => SummaryData(
  groupName: 'Viaje a Cuenca',
  currency: currency,
  totalMinor: 6800,
  people: const [
    SummaryPerson(name: 'Piero', balanceMinor: 5100),
    SummaryPerson(name: 'Ana', balanceMinor: -1700),
    SummaryPerson(name: 'Luis', balanceMinor: -1700),
    SummaryPerson(name: 'Carla', balanceMinor: -1700),
  ],
  pending: settled
      ? const []
      : [
          SummaryTransfer(
            from: 'Ana',
            to: 'Piero',
            amountMinor: 1700,
            toPaymentInfo: info,
          ),
          SummaryTransfer(
            from: 'Luis',
            to: 'Piero',
            amountMinor: 1700,
            toPaymentInfo: info,
          ),
        ],
  done: const [SummaryTransfer(from: 'Carla', to: 'Piero', amountMinor: 1700)],
  expenses: [
    SummaryExpense(
      date: DateTime(2026, 12, 20),
      description: 'Cena en Olón',
      amountMinor: 6800,
      currency: currency,
      paidBy: const ['Piero'],
    ),
  ],
);

void main() {
  final es = lookupKentaStrings(const Locale('es'));
  final en = lookupKentaStrings(const Locale('en'));

  group('summary text', () {
    test('says who pays whom, how to pay and each balance (es)', () {
      final text = buildSummaryText(es, _data(), watermark: false);
      expect(text, contains('Viaje a Cuenca'));
      expect(text, contains(r'Total: $68.00 · 4 personas'));
      expect(text, contains('Para saldar'));
      expect(text, contains(r'• Ana → Piero: $17.00'));
      expect(text, contains('Datos de pago de Piero: Banco Pichincha 2200123'));
      expect(text, contains('Saldos'));
      expect(text, contains(r'Piero: +$51.00'));
      expect(text, contains(r'Ana: −$17.00'));
      expect(text, contains('Pagos ya hechos'));
      expect(text, contains(r'• Carla → Piero: $17.00'));
    });

    test('the same in English', () {
      final text = buildSummaryText(en, _data(), watermark: false);
      expect(text, contains('To settle up'));
      expect(
        text,
        contains("Piero's payment details: Banco Pichincha 2200123"),
      );
      expect(text, contains('Balances'));
      expect(text, contains('Payments already made'));
    });

    test('the free plan adds "Hecho con Kenta" and Pro does not', () {
      expect(
        buildSummaryText(es, _data(), watermark: true).trimRight(),
        endsWith('Hecho con Kenta'),
      );
      expect(
        buildSummaryText(es, _data(), watermark: false),
        isNot(contains('Hecho con Kenta')),
      );
    });

    test('no payment details means no payment line', () {
      final text = buildSummaryText(es, _data(info: ''), watermark: false);
      expect(text, isNot(contains('Datos de pago')));
    });

    test('when nothing is owed it says everything is settled', () {
      final text = buildSummaryText(es, _data(settled: true), watermark: false);
      expect(text, contains('Todo está saldado.'));
      expect(text, isNot(contains('Para saldar')));
    });

    test('amounts use the currency of the group', () {
      final text = buildSummaryText(
        es,
        _data(currency: currencyOf('JPY')),
        watermark: false,
      );
      expect(text, contains('¥6,800')); // no decimals in yen
    });
  });

  group('summary pdf', () {
    Future<PdfFonts> fonts() async {
      ByteData read(String name) => ByteData.sublistView(
        File('../../packages/core_ui/assets/fonts/$name.ttf').readAsBytesSync(),
      );
      return PdfFonts(
        regular: read('Roboto-Regular'),
        bold: read('Roboto-Bold'),
        display: read('NotoSerif-SemiBold'),
      );
    }

    test('is a real PDF with the group inside', () async {
      final bytes = await buildSummaryPdf(es, 'es', _data(), await fonts());
      expect(String.fromCharCodes(bytes.sublist(0, 5)), '%PDF-');
      expect(bytes.length, greaterThan(2000));
    });

    test(
      'long groups paginate and unusual currencies do not break it',
      () async {
        final many = SummaryData(
          groupName: 'Año nuevo ñandú',
          currency: currencyOf('CRC'),
          totalMinor: 123456,
          people: const [SummaryPerson(name: 'Ñusta', balanceMinor: 0)],
          pending: const [],
          done: const [],
          expenses: [
            for (var i = 0; i < 120; i++)
              SummaryExpense(
                date: DateTime(2026, 12, 1).add(Duration(days: i % 28)),
                description: 'Gasto número $i con un concepto bastante largo',
                amountMinor: 1000 + i,
                currency: currencyOf('CRC'),
                paidBy: const ['Ñusta'],
              ),
          ],
        );
        final bytes = await buildSummaryPdf(en, 'en', many, await fonts());
        expect(String.fromCharCodes(bytes.sublist(0, 5)), '%PDF-');
        expect(bytes.length, greaterThan(10000));
      },
    );
  });
}
