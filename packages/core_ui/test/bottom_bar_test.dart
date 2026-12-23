import 'dart:ui' show Tristate;

import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';

void main() {
  KentaBottomBar bar(List<String> taps) => KentaBottomBar(
    items: [
      KentaBarItem(
        icon: KentaIcon.receipt,
        label: 'Gastos',
        selected: true,
        onTap: () => taps.add('Gastos'),
      ),
      KentaBarItem(
        icon: KentaIcon.plus,
        label: 'Añadir gasto',
        prominent: true,
        onTap: () => taps.add('add'),
      ),
      KentaBarItem(
        icon: KentaIcon.balance,
        label: 'Saldos',
        onTap: () => taps.add('Saldos'),
      ),
    ],
  );

  testWidgets('every slot is at least 44 x 44 and calls its handler', (
    tester,
  ) async {
    final taps = <String>[];
    await pumpKenta(
      tester,
      Align(alignment: Alignment.bottomCenter, child: bar(taps)),
    );
    for (final label in ['Gastos', 'Añadir gasto', 'Saldos']) {
      final size = tester.getSize(find.bySemanticsLabel(label).first);
      expect(size.width, greaterThanOrEqualTo(44), reason: label);
      expect(size.height, greaterThanOrEqualTo(44), reason: label);
    }
    await tester.tap(find.bySemanticsLabel('Añadir gasto'));
    await tester.tap(find.bySemanticsLabel('Saldos'));
    expect(taps, ['add', 'Saldos']);
  });

  testWidgets('the main action has no visible label but is announced', (
    tester,
  ) async {
    await pumpKenta(
      tester,
      Align(alignment: Alignment.bottomCenter, child: bar([])),
    );
    expect(find.text('Añadir gasto'), findsNothing);
    expect(find.bySemanticsLabel('Añadir gasto'), findsOneWidget);
    expect(find.text('Gastos'), findsOneWidget);
  });

  testWidgets('the selected tab is announced as selected', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpKenta(
      tester,
      Align(alignment: Alignment.bottomCenter, child: bar([])),
    );
    final node = tester.getSemantics(find.bySemanticsLabel('Gastos'));
    expect(node.flagsCollection.isSelected == Tristate.isTrue, isTrue);
    expect(node.flagsCollection.isButton, isTrue);
    final other = tester.getSemantics(find.bySemanticsLabel('Saldos'));
    expect((other.flagsCollection.isSelected == Tristate.isTrue), isFalse);
    handle.dispose();
  });

  testWidgets('fits at 130% text on a small phone', (tester) async {
    await pumpKenta(
      tester,
      Align(alignment: Alignment.bottomCenter, child: bar([])),
      textScale: 1.3,
      size: const Size(320, 568),
    );
    expect(tester.takeException(), isNull);
  });
}
