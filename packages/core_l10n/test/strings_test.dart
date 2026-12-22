import 'dart:convert';
import 'dart:io';

import 'package:core_l10n/core_l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _arb(String locale) =>
    jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync())
        as Map<String, dynamic>;

Set<String> _keys(Map<String, dynamic> arb) =>
    arb.keys.where((k) => !k.startsWith('@')).toSet();

void main() {
  test('es and en have exactly the same keys', () {
    final es = _keys(_arb('es'));
    final en = _keys(_arb('en'));
    expect(en.difference(es), isEmpty, reason: 'only in en');
    expect(es.difference(en), isEmpty, reason: 'only in es');
  });

  test('no translation is empty', () {
    for (final locale in ['es', 'en']) {
      _arb(locale).forEach((key, value) {
        if (key.startsWith('@')) return;
        expect((value as String).trim(), isNotEmpty, reason: '$locale/$key');
      });
    }
  });

  test('placeholders of en match those of es', () {
    final es = _arb('es');
    final en = _arb('en');
    final re = RegExp(r'\{(\w+)[,}]');
    for (final key in _keys(es)) {
      if (key == '@@locale') continue;
      final a = re.allMatches(es[key] as String).map((m) => m.group(1)).toSet();
      final b = re.allMatches(en[key] as String).map((m) => m.group(1)).toSet();
      expect(b, a, reason: key);
    }
  });

  group('Spanish', () {
    final s = lookupKentaStrings(const Locale('es'));
    test('plurals', () {
      expect(s.peopleCount(1), '1 persona');
      expect(s.peopleCount(4), '4 personas');
      expect(s.paymentsRemaining(0), 'Todo pagado');
      expect(s.paymentsRemaining(1), 'Falta 1 pago');
      expect(s.paymentsRemaining(3), 'Faltan 3 pagos');
      expect(s.daysAgo(1), 'hace 1 día');
      expect(s.daysAgo(2), 'hace 2 días');
    });
    test('prototype texts', () {
      expect(s.chipOwedToYou(r'$5.00'), r'Te deben $5.00');
      expect(s.groupsUsage(2, 2), '2 de 2 gratis · Pro');
      expect(s.namePaysName('Carla', 'Ana'), 'Carla paga a Ana');
      expect(s.unlockFor(r'$3.99'), r'Desbloquear por $3.99');
      expect(s.freePlanLimit(2), 'Plan gratis: hasta 2 grupos');
    });
  });

  group('English', () {
    final s = lookupKentaStrings(const Locale('en'));
    test('plurals', () {
      expect(s.peopleCount(1), '1 person');
      expect(s.peopleCount(4), '4 people');
      expect(s.paymentsRemaining(3), '3 payments left');
    });
  });

  test('both locales are supported', () {
    expect(KentaStrings.supportedLocales.map((l) => l.languageCode).toSet(), {
      'es',
      'en',
    });
  });
}
