import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Shows the palette it sees so the test can read it.
class _Probe extends StatelessWidget {
  const _Probe(this.sink);

  final List<Color> sink;

  @override
  Widget build(BuildContext context) {
    sink.add(context.kenta.palette.background);
    return const SizedBox.shrink();
  }
}

Widget _app(KentaThemeMode mode, List<Color> sink, {bool reduce = false}) =>
    MediaQuery(
      data: MediaQueryData(disableAnimations: reduce),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: KentaTheme(mode: mode, child: _Probe(sink)),
      ),
    );

void main() {
  test(
    'lerp ends are the palettes themselves and the middle is in between',
    () {
      const a = KentaPalette.light;
      const b = KentaPalette.dark;
      expect(identical(KentaPalette.lerp(a, b, 0), a), isTrue);
      expect(identical(KentaPalette.lerp(a, b, 1), b), isTrue);
      final mid = KentaPalette.lerp(a, b, .5);
      expect(mid.background, isNot(a.background));
      expect(mid.background, isNot(b.background));
      expect(mid.gradient.length, a.gradient.length);
    },
  );

  testWidgets('first build shows the palette at once, no animation', (
    tester,
  ) async {
    final seen = <Color>[];
    await tester.pumpWidget(_app(KentaThemeMode.dark, seen));
    expect(seen.last, KentaPalette.dark.background);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('changing the mode cross-fades and ends on the new palette', (
    tester,
  ) async {
    final seen = <Color>[];
    await tester.pumpWidget(_app(KentaThemeMode.light, seen));
    await tester.pumpWidget(_app(KentaThemeMode.dark, seen));
    await tester.pump(KentaTheme.fade ~/ 2);
    final mid = seen.last;
    expect(mid, isNot(KentaPalette.light.background));
    expect(mid, isNot(KentaPalette.dark.background));
    await tester.pumpAndSettle();
    expect(seen.last, KentaPalette.dark.background);
  });

  testWidgets('with reduce motion the change is immediate', (tester) async {
    final seen = <Color>[];
    await tester.pumpWidget(_app(KentaThemeMode.light, seen, reduce: true));
    await tester.pumpWidget(_app(KentaThemeMode.dark, seen, reduce: true));
    expect(seen.last, KentaPalette.dark.background);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
