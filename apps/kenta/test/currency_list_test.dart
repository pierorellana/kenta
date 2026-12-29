import 'package:core_l10n/core_l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenta/src/screens/currency_sheet.dart';
import 'package:split_engine/split_engine.dart';

void main() {
  test('every currency has a real name in Spanish and in English', () {
    final es = lookupKentaStrings(const Locale('es'));
    final en = lookupKentaStrings(const Locale('en'));
    for (final c in kCurrencies) {
      expect(es.currencyName(c.code), isNot(c.code), reason: 'es ${c.code}');
      expect(en.currencyName(c.code), c.name, reason: 'en ${c.code}');
    }
  });

  test('search folds case and accents', () {
    expect(foldForSearch('Dólar Estadounidense'), 'dolar estadounidense');
    expect(foldForSearch('  Colón '), 'colon');
  });
}
