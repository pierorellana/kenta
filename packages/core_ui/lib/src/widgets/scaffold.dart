import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../motion/entrances.dart';
import '../theme/kenta_theme.dart';
import '../tokens/metrics.dart';
import 'backdrop.dart';

/// Base of a screen: gradient header + glow, safe areas, a scrollable [body]
/// and an optional [bottom] bar pinned over it (the main button).
///
/// The body scrolls under the bottom bar, which fades in from the background
/// colour, so a long list never ends in a hard edge above the button.
class KentaScaffold extends StatefulWidget {
  const KentaScaffold({
    required this.body,
    this.bottom,
    this.backdrop = KentaBackdropStyle.standard,
    this.animateEntrance = false,
    this.padding = const EdgeInsets.symmetric(
      horizontal: KentaMetrics.screenPadding,
    ),
    this.controller,
    super.key,
  });

  /// Content of the screen. Scrolls when it does not fit.
  final Widget body;

  /// Pinned under the body, above the bottom safe area.
  final Widget? bottom;
  final KentaBackdropStyle backdrop;

  /// Slides the whole screen in (500 ms). Skipped with "reduce motion".
  final bool animateEntrance;
  final EdgeInsetsGeometry padding;
  final ScrollController? controller;

  @override
  State<KentaScaffold> createState() => _KentaScaffoldState();
}

class _KentaScaffoldState extends State<KentaScaffold> {
  final _bottomKey = GlobalKey();
  double _bottomHeight = 0;

  /// Height of the fade above the button.
  static const double _fade = 28;

  void _measure() {
    final box = _bottomKey.currentContext?.findRenderObject() as RenderBox?;
    final height = box != null && box.hasSize ? box.size.height : 0.0;
    if (height != _bottomHeight && mounted) {
      setState(() => _bottomHeight = height);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kenta.palette;
    final hasBottom = widget.bottom != null;
    // With the keyboard up, the bar rides on top of it and the scrolling area
    // shrinks to what is left (above the bar), so the field being typed in is
    // always inside the visible part and the text field's own "scroll the
    // caret into view" works. The widget tree keeps the same shape either
    // way, so focus and scroll position survive the keyboard coming and going.
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final typing = keyboard > 0;
    if (hasBottom) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _measure());
    }
    final scrollBottom = typing
        ? keyboard + (hasBottom ? _bottomHeight : 0)
        : 0.0;
    Widget content = Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          bottom: scrollBottom,
          child: SafeArea(
            bottom: !hasBottom && !typing,
            child: SingleChildScrollView(
              controller: widget.controller,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: widget.padding.add(
                EdgeInsets.only(
                  bottom: typing ? 16 : (hasBottom ? _bottomHeight + 8 : 24),
                ),
              ),
              child: widget.body,
            ),
          ),
        ),
        if (hasBottom)
          Positioned(
            left: 0,
            right: 0,
            bottom: keyboard,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [palette.background.withAlpha(0), palette.background],
                  stops: const [0, 0.45],
                ),
              ),
              child: SafeArea(
                top: false,
                bottom: keyboard == 0,
                minimum: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  key: _bottomKey,
                  padding: widget.padding.add(
                    const EdgeInsets.only(top: _fade),
                  ),
                  child: widget.bottom,
                ),
              ),
            ),
          ),
      ],
    );
    content = Stack(
      fit: StackFit.expand,
      children: [
        KentaBackdrop(style: widget.backdrop),
        content,
      ],
    );
    if (widget.animateEntrance) content = ScreenEntrance(child: content);
    return ColoredBox(color: palette.background, child: content);
  }
}
