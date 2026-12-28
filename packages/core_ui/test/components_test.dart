import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';

Widget _box(Widget child) => Align(alignment: Alignment.topLeft, child: child);

void main() {
  testWidgets('a long back link shortens instead of overflowing', (
    tester,
  ) async {
    await pumpKenta(
      tester,
      SizedBox(
        width: 240,
        child: KentaNavBar(
          leading: BackLink(
            label: 'Un nombre de grupo extremadamente largo para la barra',
            onPressed: () {},
          ),
          trailing: GlassCircleButton(
            icon: KentaIcon.share,
            semanticLabel: 'Más',
            onPressed: () {},
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the trailing button sits at the right edge of the bar', (
    tester,
  ) async {
    await pumpKenta(
      tester,
      SizedBox(
        width: 300,
        child: KentaNavBar(
          leading: BackLink(label: 'Grupos', onPressed: () {}),
          trailing: GlassCircleButton(
            icon: KentaIcon.share,
            semanticLabel: 'Más',
            onPressed: () {},
          ),
        ),
      ),
    );
    final bar = tester.getRect(find.byType(KentaNavBar));
    final button = tester.getRect(find.byType(GlassCircleButton));
    expect(button.right, bar.right);
    final back = tester.getRect(find.byType(BackLink));
    expect(back.left, bar.left);
  });

  testWidgets('every icon draws at its natural proportions', (tester) async {
    await pumpKenta(
      tester,
      Wrap(
        children: [
          for (final icon in KentaIcon.values)
            KentaIconView(icon, color: const Color(0xFF000000), size: 24),
        ],
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(KentaIconView), findsNWidgets(KentaIcon.values.length));
  });

  group('touch targets and semantics', () {
    testWidgets('PrimaryButton: 52 px (56 hero), pill, labelled button', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await pumpKenta(
        tester,
        Column(
          children: [
            PrimaryButton(label: 'Guardar', onPressed: () => taps++),
            PrimaryButton(label: 'Crear', hero: true, onPressed: () {}),
          ],
        ),
      );
      expect(tester.getSize(find.byType(PrimaryButton).first).height, 52);
      expect(tester.getSize(find.byType(PrimaryButton).last).height, 56);
      expect(
        tester.getSemantics(find.byType(PrimaryButton).first),
        matchesSemantics(
          label: 'Guardar',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      await tester.tap(find.text('Guardar'));
      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('PrimaryButton disabled ignores taps and says so', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpKenta(
        tester,
        const PrimaryButton(label: 'Guardar', onPressed: null),
      );
      await tester.tap(find.text('Guardar'), warnIfMissed: false);
      expect(
        tester.getSemantics(find.byType(PrimaryButton)),
        matchesSemantics(
          label: 'Guardar',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
      handle.dispose();
    });

    testWidgets('GlassCircleButton is 44x44 and announces its label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpKenta(
        tester,
        _box(
          GlassCircleButton(
            icon: KentaIcon.close,
            semanticLabel: 'Cerrar',
            onPressed: () {},
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(GlassCircleButton)),
        const Size(44, 44),
      );
      expect(find.bySemanticsLabel('Cerrar'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('Pressable grows small children to 44 px', (tester) async {
      await pumpKenta(
        tester,
        _box(
          Pressable(
            onTap: () {},
            semanticLabel: 'x',
            child: const SizedBox(width: 10, height: 10),
          ),
        ),
      );
      expect(tester.getSize(find.byType(Pressable)), const Size(44, 44));
    });

    testWidgets('CheckRing: 44 px target, toggles, announces selected', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var checked = false;
      await pumpKenta(
        tester,
        StatefulBuilder(
          builder: (context, setState) => _box(
            CheckRing(
              checked: checked,
              semanticLabel: 'Carla paga a Ana',
              onChanged: (v) => setState(() => checked = v),
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byType(CheckRing)), const Size(44, 44));
      expect(
        tester.getSemantics(find.byType(CheckRing)),
        matchesSemantics(
          label: 'Carla paga a Ana',
          isButton: true,
          hasSelectedState: true,
          isSelected: false,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      await tester.tap(find.byType(CheckRing));
      await tester.pump(const Duration(milliseconds: 300));
      expect(checked, isTrue);
      expect(
        tester.getSemantics(find.byType(CheckRing)),
        matchesSemantics(
          label: 'Carla paga a Ana',
          isButton: true,
          hasSelectedState: true,
          isSelected: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets(
      'ListRow with onTap is at least 44 px and is one semantic button',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pumpKenta(
          tester,
          ListRow(
            title: 'Hospedaje',
            subtitle: 'Pagó Ana',
            semanticLabel: 'Hospedaje, Pagó Ana',
            onTap: () {},
          ),
        );
        expect(
          tester.getSize(find.byType(ListRow)).height,
          greaterThanOrEqualTo(44),
        );
        expect(find.bySemanticsLabel('Hospedaje, Pagó Ana'), findsOneWidget);
        handle.dispose();
      },
    );
  });

  group('SegmentedControl', () {
    testWidgets('selects and moves the pill', (tester) async {
      var index = 0;
      await pumpKenta(
        tester,
        StatefulBuilder(
          builder: (context, setState) => SegmentedControl(
            labels: const ['Gastos', 'Saldos'],
            selectedIndex: index,
            onChanged: (v) => setState(() => index = v),
          ),
        ),
      );
      final pill = find.descendant(
        of: find.byType(AnimatedAlign),
        matching: find.byType(FractionallySizedBox),
      );
      final before = tester.getCenter(pill).dx;
      await tester.tap(find.text('Saldos'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final mid = tester.getCenter(pill).dx;
      await tester.pump(const Duration(milliseconds: 500));
      final after = tester.getCenter(pill).dx;
      expect(index, 1);
      expect(mid, greaterThan(before));
      expect(mid, lessThan(after), reason: 'the pill slides, it does not jump');
      expect(after, greaterThan(tester.getCenter(find.text('Gastos')).dx));
    });

    testWidgets('with reduce motion the pill jumps at once', (tester) async {
      var index = 0;
      await pumpKenta(
        tester,
        disableAnimations: true,
        StatefulBuilder(
          builder: (context, setState) => SegmentedControl(
            labels: const ['Gastos', 'Saldos'],
            selectedIndex: index,
            onChanged: (v) => setState(() => index = v),
          ),
        ),
      );
      await tester.tap(find.text('Saldos'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('exposes each option as a selectable button', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpKenta(
        tester,
        SegmentedControl(
          labels: const ['Gastos', 'Saldos'],
          selectedIndex: 1,
          onChanged: (_) {},
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Saldos')),
        matchesSemantics(
          label: 'Saldos',
          isButton: true,
          hasSelectedState: true,
          isSelected: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });
  });

  group('Avatar', () {
    testWidgets('shows the first letter in capitals and ignores text scale', (
      tester,
    ) async {
      await pumpKenta(
        tester,
        _box(const Avatar(initial: 'ana')),
        textScale: 1.3,
      );
      expect(find.text('A'), findsOneWidget);
      expect(tester.getSize(find.byType(Avatar)), const Size(40, 40));
      final style = tester.widget<Text>(find.text('A')).style!;
      expect(style.fontSize, 15);
      expect(
        MediaQuery.textScalerOf(tester.element(find.text('A'))).scale(15),
        15,
      );
    });

    testWidgets('group avatars are rounded squares', (tester) async {
      await pumpKenta(
        tester,
        _box(const Avatar(initial: 'M', size: 48, square: true)),
      );
      final box = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(Avatar),
          matching: find.byType(DecoratedBox),
        ),
      );
      expect((box.decoration as BoxDecoration).shape, BoxShape.rectangle);
      expect(
        (box.decoration as BoxDecoration).borderRadius,
        BorderRadius.circular(14),
      );
    });
  });

  group('no shadow on text', () {
    testWidgets('titles, amounts and chips render without shadows', (
      tester,
    ) async {
      await pumpKenta(
        tester,
        const Column(
          children: [
            LargeTitle('Grupos', animate: false),
            AmountText(r'$5.00', size: AmountSize.hero),
            KentaChip('Te deben'),
            SectionHeader('Tus grupos'),
          ],
        ),
      );
      for (final text in tester.widgetList<Text>(find.byType(Text))) {
        expect(
          text.style?.shadows ?? const <Shadow>[],
          isEmpty,
          reason: text.data,
        );
      }
    });
  });

  group('entrance animations', () {
    double opacityOf(WidgetTester tester, Type type) => tester
        .widget<Opacity>(
          find.descendant(
            of: find.byType(type),
            matching: find.byType(Opacity),
          ),
        )
        .opacity;

    testWidgets('FlipIn starts hidden, ends visible after 900 ms', (
      tester,
    ) async {
      await pumpKenta(tester, const FlipIn(child: Text('Hola')));
      expect(opacityOf(tester, FlipIn), 0);
      await tester.pump(const Duration(milliseconds: 450));
      final mid = opacityOf(tester, FlipIn);
      expect(mid, inInclusiveRange(0.3, 1));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text('Hola'), findsOneWidget);
    });

    testWidgets('RiseIn respects its delay', (tester) async {
      await pumpKenta(
        tester,
        const RiseIn(delay: Duration(milliseconds: 300), child: Text('Hola')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(opacityOf(tester, RiseIn), 0, reason: 'still waiting');
      await tester.pump(const Duration(milliseconds: 200));
      expect(opacityOf(tester, RiseIn), greaterThan(0));
      await tester.pump(const Duration(milliseconds: 800));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('staggered cascade spaces elements by 80 ms', (tester) async {
      await pumpKenta(
        tester,
        Column(
          children: [
            for (var i = 0; i < 3; i++)
              RiseIn.staggered(index: i, child: Text('item $i')),
          ],
        ),
      );
      final items = find.byType(RiseIn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      double o(int i) => tester
          .widget<Opacity>(
            find.descendant(of: items.at(i), matching: find.byType(Opacity)),
          )
          .opacity;
      expect(o(0), greaterThan(o(1)));
      expect(o(1), greaterThan(o(2)));
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('PopIn and ScreenEntrance finish and keep the child', (
      tester,
    ) async {
      await pumpKenta(
        tester,
        const ScreenEntrance(child: PopIn(child: Text('Hola'))),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text('Hola'), findsOneWidget);
    });

    testWidgets(
      'keeps the child state when the parent rebuilds after the end',
      (tester) async {
        final notifier = ValueNotifier<int>(0);
        await pumpKenta(
          tester,
          ValueListenableBuilder<int>(
            valueListenable: notifier,
            builder: (context, value, _) =>
                ScreenEntrance(child: _Counter(rebuilds: value)),
          ),
        );
        await tester.tap(find.byType(_Counter));
        await tester.pump(const Duration(seconds: 1));
        expect(tester.hasRunningAnimations, isFalse);
        expect(find.text('taps: 1 / 0'), findsOneWidget);
        // Once the entrance is over, a rebuild drops its wrappers; the child's
        // state (text fields, scroll, streams) must not be thrown away.
        notifier.value = 1;
        await tester.pump();
        expect(find.text('taps: 1 / 1'), findsOneWidget);
      },
    );

    testWidgets('does not replay when the parent rebuilds', (tester) async {
      final notifier = ValueNotifier<int>(0);
      await pumpKenta(
        tester,
        ValueListenableBuilder<int>(
          valueListenable: notifier,
          builder: (context, value, _) => FlipIn(child: Text('v$value')),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      expect(tester.hasRunningAnimations, isFalse);
      notifier.value = 1;
      await tester.pump();
      expect(find.text('v1'), findsOneWidget);
      expect(
        tester.hasRunningAnimations,
        isFalse,
        reason: 'a rebuild must not start it again',
      );
      expect(
        find.descendant(
          of: find.byType(FlipIn),
          matching: find.byType(Opacity),
        ),
        findsNothing,
      );
    });
  });

  group('reduce motion', () {
    testWidgets('entrances show the final state at once, with no animation', (
      tester,
    ) async {
      await pumpKenta(
        tester,
        disableAnimations: true,
        const Column(
          children: [
            ScreenEntrance(child: Text('a')),
            FlipIn(child: Text('b')),
            RiseIn(delay: Duration(milliseconds: 300), child: Text('c')),
            PopIn(child: Text('d')),
          ],
        ),
      );
      // First frame, no time elapsed.
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.byType(Opacity), findsNothing);
      for (final t in ['a', 'b', 'c', 'd']) {
        expect(find.text(t), findsOneWidget);
      }
    });

    testWidgets('loops (logo float, glow) stay still', (tester) async {
      await pumpKenta(
        tester,
        disableAnimations: true,
        const Stack(
          children: [
            KentaBackdrop(),
            Floating(child: KentaLogo()),
          ],
        ),
      );
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('loops run when motion is allowed', (tester) async {
      await pumpKenta(
        tester,
        const Floating(child: SizedBox(width: 10, height: 10)),
      );
      expect(tester.hasRunningAnimations, isTrue);
    });

    testWidgets('pressing a button does not scale it', (tester) async {
      await pumpKenta(
        tester,
        disableAnimations: true,
        _box(
          Pressable(
            onTap: () {},
            semanticLabel: 'x',
            child: const SizedBox(width: 60, height: 60),
          ),
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(Pressable)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.getSize(find.byType(Pressable)), const Size(60, 60));
      expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
      await gesture.up();
    });

    testWidgets('pressing sinks to 0.97 when motion is allowed', (
      tester,
    ) async {
      await pumpKenta(
        tester,
        _box(
          Pressable(
            onTap: () {},
            semanticLabel: 'x',
            child: const SizedBox(width: 60, height: 60),
          ),
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(Pressable)),
      );
      await tester.pump();
      expect(
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
        0.97,
      );
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
    });
  });

  group('KentaScaffold', () {
    testWidgets('lays out body and pinned bottom at 130% text', (tester) async {
      await pumpKenta(
        tester,
        textScale: 1.3,
        KentaScaffold(
          body: const Column(
            children: [LargeTitle('Viaje a Montañita', animate: false)],
          ),
          bottom: PrimaryButton(label: 'Añadir gasto', onPressed: () {}),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Añadir gasto'), findsOneWidget);
      final bottom = tester.getBottomLeft(find.byType(PrimaryButton)).dy;
      expect(bottom, lessThanOrEqualTo(844));
    });

    testWidgets('long content scrolls and its end clears the bottom button', (
      tester,
    ) async {
      await pumpKenta(
        tester,
        KentaScaffold(
          body: Column(
            children: [
              for (var i = 0; i < 40; i++)
                SizedBox(height: 60, child: Text('fila $i')),
              const SizedBox(
                key: ValueKey('end'),
                height: 40,
                child: Text('final'),
              ),
            ],
          ),
          bottom: PrimaryButton(label: 'Añadir gasto', onPressed: () {}),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -5000),
      );
      await tester.pump(const Duration(milliseconds: 500));
      final endBottom = tester
          .getBottomLeft(find.byKey(const ValueKey('end')))
          .dy;
      final buttonTop = tester.getTopLeft(find.byType(PrimaryButton)).dy;
      expect(endBottom, lessThanOrEqualTo(buttonTop));
    });

    testWidgets('theme follows the requested mode', (tester) async {
      late KentaPalette seen;
      await pumpKenta(
        tester,
        mode: KentaThemeMode.dark,
        Builder(
          builder: (context) {
            seen = context.kenta.palette;
            return const SizedBox();
          },
        ),
      );
      expect(seen, KentaPalette.dark);
    });
  });
}

/// Holds state so a test can tell whether it was thrown away.
class _Counter extends StatefulWidget {
  const _Counter({this.rebuilds = 0});

  final int rebuilds;

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => setState(() => _taps++),
    child: SizedBox(
      width: 200,
      height: 100,
      child: Text('taps: $_taps / ${widget.rebuilds}'),
    ),
  );
}
