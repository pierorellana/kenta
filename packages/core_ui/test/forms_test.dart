import 'package:core_ui/core_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';

void main() {
  group('KentaTextField', () {
    testWidgets('shows the hint while empty and hides it when typing', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await pumpKenta(
        tester,
        KentaTextField(
          controller: controller,
          hint: 'Ej. Viaje a Cuenca',
          semanticLabel: 'Nombre',
        ),
      );
      expect(find.text('Ej. Viaje a Cuenca'), findsOneWidget);
      await tester.tap(find.byType(KentaTextField));
      await tester.pump();
      tester.testTextInput.enterText('Cena');
      await tester.pump();
      expect(controller.text, 'Cena');
      expect(find.text('Ej. Viaje a Cuenca'), findsNothing);
    });

    testWidgets('is at least 44 px tall, labelled, and has no text shadow', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await pumpKenta(
        tester,
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 200,
            child: KentaTextField(
              controller: controller,
              semanticLabel: 'Concepto',
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(KentaTextField)).height,
        greaterThanOrEqualTo(44),
      );
      expect(find.bySemanticsLabel('Concepto'), findsOneWidget);
      final editable = tester.widget<EditableText>(find.byType(EditableText));
      expect(editable.style.shadows ?? const <Shadow>[], isEmpty);
      handle.dispose();
    });

    testWidgets('respects maxLength', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await pumpKenta(
        tester,
        KentaTextField(
          controller: controller,
          semanticLabel: 'Nombre',
          maxLength: 5,
        ),
      );
      await tester.tap(find.byType(KentaTextField));
      await tester.pump();
      tester.testTextInput.enterText('abcdefgh');
      await tester.pump();
      expect(controller.text, 'abcde');
    });
  });

  group('DecimalTextInputFormatter', () {
    TextEditingValue run(DecimalTextInputFormatter f, String from, String to) =>
        f.formatEditUpdate(
          TextEditingValue(text: from),
          TextEditingValue(text: to),
        );

    test('accepts digits and one separator with limited decimals', () {
      final f = DecimalTextInputFormatter(decimals: 2);
      expect(run(f, '', '6').text, '6');
      expect(run(f, '6', '68.').text, '68.');
      expect(run(f, '68.', '68.5').text, '68.5');
      expect(run(f, '68.5', '68.50').text, '68.50');
      expect(run(f, '68,5', '68,50').text, '68,50');
    });

    test(
      'rejects letters, a second separator, extra decimals and too many digits',
      () {
        final f = DecimalTextInputFormatter(decimals: 2);
        expect(run(f, '68', '68a').text, '68');
        expect(run(f, '68.5', '68.5.').text, '68.5');
        expect(run(f, '68.50', '68.505').text, '68.50');
        expect(run(f, '-', '-5').text, '-');
        expect(run(f, '1' * 12, '1' * 13).text, '1' * 12);
      },
    );

    test('currencies without decimals take no separator', () {
      final f = DecimalTextInputFormatter(decimals: 0);
      expect(run(f, '15', '15.').text, '15');
      expect(run(f, '15', '150').text, '150');
    });
  });

  group('sheet, confirm and toast', () {
    testWidgets('showKentaConfirm returns true only on confirm', (
      tester,
    ) async {
      bool? result;
      await pumpKenta(
        tester,
        Builder(
          builder: (context) => Pressable(
            onTap: () async => result = await showKentaConfirm(
              context,
              title: '¿Borrar gasto?',
              message: 'Se puede deshacer.',
              confirmLabel: 'Borrar',
              cancelLabel: 'Cancelar',
              destructive: true,
            ),
            semanticLabel: 'abrir',
            child: const Text('abrir'),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('¿Borrar gasto?'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(result, isFalse);

      await tester.tap(find.text('abrir'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Borrar'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(result, isTrue);
    });

    testWidgets('showKentaSheet shows content and closes on barrier tap', (
      tester,
    ) async {
      await pumpKenta(
        tester,
        Builder(
          builder: (context) => Pressable(
            onTap: () => showKentaSheet<void>(
              context,
              dismissLabel: 'Cerrar',
              builder: (_) => const SheetTitle('Moneda'),
            ),
            semanticLabel: 'abrir',
            child: const Text('abrir'),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Moneda'), findsOneWidget);
      await tester.tapAt(const Offset(195, 60));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Moneda'), findsNothing);
    });

    testWidgets('KentaToast shows, runs the action once and disappears', (
      tester,
    ) async {
      var undone = 0;
      await pumpKenta(
        tester,
        Builder(
          builder: (context) => Pressable(
            onTap: () => KentaToast.show(
              context,
              message: 'Gasto borrado',
              actionLabel: 'Deshacer',
              onAction: () => undone++,
              duration: const Duration(seconds: 3),
            ),
            semanticLabel: 'mostrar',
            child: const Text('mostrar'),
          ),
        ),
      );
      await tester.tap(find.text('mostrar'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Gasto borrado'), findsOneWidget);
      await tester.tap(find.text('Deshacer'));
      await tester.pump();
      expect(undone, 1);
      expect(find.text('Gasto borrado'), findsNothing);

      // It also goes away on its own.
      await tester.tap(find.text('mostrar'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Gasto borrado'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Gasto borrado'), findsNothing);
      expect(undone, 1);
    });
  });

  group('date picker', () {
    Future<void> open(
      WidgetTester tester,
      void Function(DateTime?) onResult,
    ) async {
      await pumpKenta(
        tester,
        Builder(
          builder: (context) => Pressable(
            onTap: () async => onResult(
              await showKentaDatePicker(
                context,
                initial: DateTime(2026, 12, 19),
                firstDate: DateTime(2026, 11, 20),
                lastDate: DateTime(2026, 12, 22),
                title: 'Fecha',
                confirmLabel: 'Listo',
                dismissLabel: 'Cerrar',
                previousMonthLabel: 'Mes anterior',
                nextMonthLabel: 'Mes siguiente',
                locale: const Locale('es'),
              ),
            ),
            semanticLabel: 'abrir',
            child: const Text('abrir'),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pump(); // the route starts its animation
      await tester.pump(const Duration(milliseconds: 500));
    }

    testWidgets('picks a day', (tester) async {
      DateTime? picked;
      await open(tester, (d) => picked = d);
      expect(find.text('Diciembre de 2026'), findsOneWidget);
      await tester.tap(find.text('15'));
      await tester.pump();
      await tester.tap(find.text('Listo'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(picked, DateTime(2026, 12, 15));
    });

    testWidgets('days outside the range cannot be chosen', (tester) async {
      DateTime? picked;
      await open(tester, (d) => picked = d);
      await tester.tap(find.text('30'), warnIfMissed: false);
      await tester.pump();
      await tester.tap(find.text('Listo'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(picked, DateTime(2026, 12, 19), reason: 'still the initial day');
    });

    testWidgets('navigates months within the range only', (tester) async {
      final handle = tester.ensureSemantics();
      await open(tester, (_) {});
      await tester.tap(
        find.bySemanticsLabel('Mes siguiente'),
        warnIfMissed: false,
      );
      await tester.pump();
      expect(
        find.text('Diciembre de 2026'),
        findsOneWidget,
        reason: 'no later month',
      );
      await tester.tap(find.bySemanticsLabel('Mes anterior'));
      await tester.pump();
      expect(find.text('Noviembre de 2026'), findsOneWidget);
      handle.dispose();
    });
  });

  group('KentaSwitch', () {
    Future<void> pumpSwitch(
      WidgetTester tester, {
      required ValueNotifier<bool> value,
      bool reduce = false,
    }) => pumpKenta(
      tester,
      Center(
        child: ValueListenableBuilder<bool>(
          valueListenable: value,
          builder: (context, on, _) => KentaSwitch(
            value: on,
            onChanged: (v) => value.value = v,
            semanticLabel: 'Varios pagadores',
          ),
        ),
      ),
      disableAnimations: reduce,
    );

    testWidgets('toggles when tapped and says its state', (tester) async {
      final handle = tester.ensureSemantics();
      final value = ValueNotifier(false);
      await pumpSwitch(tester, value: value);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Varios pagadores')),
        isSemantics(
          label: 'Varios pagadores',
          hasToggledState: true,
          isToggled: false,
        ),
      );
      await tester.tap(find.byType(KentaSwitch));
      await tester.pump(const Duration(milliseconds: 400));
      expect(value.value, isTrue);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Varios pagadores')),
        isSemantics(
          label: 'Varios pagadores',
          hasToggledState: true,
          isToggled: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('has a touch target of at least 44 px', (tester) async {
      await pumpSwitch(tester, value: ValueNotifier(false));
      final size = tester.getSize(find.byType(KentaSwitch));
      expect(size.height, greaterThanOrEqualTo(44));
      expect(size.width, greaterThanOrEqualTo(44));
    });

    testWidgets('with reduce motion it changes at once', (tester) async {
      final value = ValueNotifier(false);
      await pumpSwitch(tester, value: value, reduce: true);
      await tester.tap(find.byType(KentaSwitch));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      expect(value.value, isTrue);
    });
  });

  group('KentaPageRoute', () {
    testWidgets('a page rests at 0; the one below drifts left while covered', (
      tester,
    ) async {
      late BuildContext context;
      await pumpKenta(
        tester,
        Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      );
      final navigator = Navigator.of(context);
      navigator.push(KentaPageRoute<void>(builder: (_) => const Text('first')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      // Settled: exactly at rest, not pushed aside.
      expect(tester.getTopLeft(find.text('first')).dx, 0);

      navigator.push(
        KentaPageRoute<void>(builder: (_) => const Text('second')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      // Half-way: the new page comes in from the right while the one
      // underneath has started to drift left.
      expect(tester.getTopLeft(find.text('second')).dx, greaterThan(0));
      expect(tester.getTopLeft(find.text('first')).dx, lessThan(0));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getTopLeft(find.text('second')).dx, 0);

      navigator.pop();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getTopLeft(find.text('first')).dx, 0);
    });

    group('swipe from the left edge to go back (iOS)', () {
      Future<NavigatorState> pushTwo(WidgetTester tester) async {
        late BuildContext context;
        await pumpKenta(
          tester,
          Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        );
        final navigator = Navigator.of(context);
        navigator.push(
          KentaPageRoute<void>(builder: (_) => const Text('first')),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        navigator.push(
          KentaPageRoute<void>(builder: (_) => const Text('second')),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        return navigator;
      }

      testWidgets('a long drag from the edge goes back', (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        await pushTwo(tester);
        await tester.dragFrom(const Offset(5, 300), const Offset(300, 0));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('second'), findsNothing);
        expect(find.text('first'), findsOneWidget);
        expect(tester.getTopLeft(find.text('first')).dx, 0);
      });

      testWidgets('a short drag springs back and stays', (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        await pushTwo(tester);
        final gesture = await tester.startGesture(const Offset(5, 300));
        await gesture.moveBy(const Offset(60, 0));
        await tester.pump();
        expect(tester.getTopLeft(find.text('second')).dx, greaterThan(0));
        await gesture.up();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('second'), findsOneWidget);
        expect(tester.getTopLeft(find.text('second')).dx, 0);
      });

      testWidgets('a drag that starts away from the edge does nothing', (
        tester,
      ) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        await pushTwo(tester);
        await tester.dragFrom(const Offset(200, 300), const Offset(150, 0));
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('second'), findsOneWidget);
      });

      testWidgets('not on Android: the system gesture does it', (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        await pushTwo(tester);
        await tester.dragFrom(const Offset(5, 300), const Offset(300, 0));
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('second'), findsOneWidget);
      });
    });
  });
}
