import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

/// The same central flow in English: texts, plurals and the way money is
/// shown must hold in both languages.
void main() {
  testWidgets('English: group, expense, balances, payment, share', (
    tester,
  ) async {
    final storage = memoryStorage();
    addTearDown(() => tester.runAsync(storage.database.close));
    final services = TestServices();
    await pumpKentaApp(
      tester,
      storage,
      locale: const Locale('en'),
      services: services,
    );

    await tapText(tester, 'Create my first group');
    await typeInto(tester, 0, 'Trip');
    await tapText(tester, 'Add person');
    await typeInto(tester, 1, 'Ana');
    await tapText(tester, 'Add person');
    await typeInto(tester, 2, 'Luis');
    await tapText(tester, 'Create group');
    expect(find.text('You, Ana and Luis · USD'), findsOneWidget);

    await tapText(tester, 'Add expense');
    await typeInto(tester, 0, '100');
    await typeInto(tester, 1, 'Dinner');
    await tapText(tester, 'Save expense');
    expect(find.text('Expense saved on your phone'), findsOneWidget);
    expect(find.text('Dinner'), findsOneWidget);

    await tapText(tester, 'Balances');
    // 100.00 among three: 33.34 / 33.33 / 33.33 -> they owe 66.66 to me.
    expect(find.text(r'You are owed $66.66'), findsOneWidget);
    expect(find.text('2 payments left'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(RegExp('Mark as paid: Ana')).first);
    await settle(tester);
    expect(find.text('1 payment left'), findsOneWidget);

    await tapText(tester, 'Share summary');
    await tapText(tester, 'Share as text');
    final text = services.share.texts.single;
    expect(text, contains('Trip'));
    expect(text, contains(r'$100.00'));
  });
}
