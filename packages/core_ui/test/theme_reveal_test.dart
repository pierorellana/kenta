import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app({bool reduce = false}) => MediaQuery(
  data: MediaQueryData(disableAnimations: reduce),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: KentaTheme(
      mode: KentaThemeMode.dark,
      child: KentaThemeReveal(
        child: Builder(
          builder: (context) =>
              ColoredBox(color: context.kenta.palette.background),
        ),
      ),
    ),
  ),
);

KentaThemeRevealHandle _handle(WidgetTester tester) =>
    KentaThemeReveal.maybeOf(tester.element(find.byType(ColoredBox).first))!;

void main() {
  testWidgets('capture starts a reveal that ends by itself', (tester) async {
    await tester.pumpWidget(_app());
    await tester.runAsync(
      () => _handle(tester).capture(const Offset(100, 100)),
    );
    await tester.pump(KentaThemeReveal.duration ~/ 2);
    expect(tester.hasRunningAnimations, isTrue);
    expect(find.byType(CustomPaint), findsWidgets);
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('with reduce motion there is no reveal', (tester) async {
    await tester.pumpWidget(_app(reduce: true));
    await tester.runAsync(
      () => _handle(tester).capture(const Offset(100, 100)),
    );
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a second capture while one runs is ignored', (tester) async {
    await tester.pumpWidget(_app());
    final handle = _handle(tester);
    await tester.runAsync(() => handle.capture(const Offset(10, 10)));
    await tester.runAsync(() => handle.capture(const Offset(50, 50)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
