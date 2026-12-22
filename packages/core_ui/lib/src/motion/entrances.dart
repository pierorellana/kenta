import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../tokens/motion.dart';

/// Base of every entrance animation.
///
/// * It plays **once**, when the widget first appears. Rebuilding the parent
///   never replays it (the controller lives in the [State]).
/// * Until [delay] has passed the child stays in its "from" state, hidden.
/// * With "reduce motion" the child is shown in its final state at once, with
///   no controller, no wrapper and no scheduled frames.
/// * It never blocks touches: transforms keep hit-testing working.
abstract class _Entrance extends StatefulWidget {
  const _Entrance({
    required this.child,
    required this.duration,
    required this.curve,
    this.delay = Duration.zero,
    super.key,
  });

  final Widget child;
  final Duration duration;
  final Curve curve;
  final Duration delay;
}

abstract class _EntranceState<T extends _Entrance> extends State<T>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  bool _started = false;

  /// Keeps the child's state (text fields, scroll position, streams) when the
  /// animation ends and the wrappers around it go away.
  final _childKey = GlobalKey();

  Duration get _total => widget.delay + widget.duration;

  /// Applies the animation at [t] (eased progress, 0 = from, 1 = final).
  Widget apply(double t, Widget child);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (KentaMotion.reduced(context)) return;
    final controller = AnimationController(vsync: this, duration: _total);
    _controller = controller;
    controller.forward();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  double _eased(double raw) {
    final totalMs = _total.inMicroseconds;
    final start = widget.delay.inMicroseconds / totalMs;
    if (raw <= start) return 0;
    final local = ((raw - start) / (1 - start)).clamp(0.0, 1.0);
    return widget.curve.transform(local);
  }

  @override
  Widget build(BuildContext context) {
    final child = KeyedSubtree(key: _childKey, child: widget.child);
    final controller = _controller;
    if (controller == null || controller.isCompleted) return child;
    return AnimatedBuilder(
      animation: controller,
      child: child,
      builder: (context, child) => apply(_eased(controller.value), child!),
    );
  }
}

Widget _fade(double t, Widget child) =>
    Opacity(opacity: t.clamp(0.0, 1.0), child: child);

Matrix4 _tilt({
  required double perspective,
  required double dy,
  required double angle,
}) {
  // CSS: perspective(d) translateY(dy) rotateX(angle)
  return Matrix4.identity()
    ..setEntry(3, 2, -1 / perspective)
    ..translateByDouble(0, dy, 0, 1)
    ..rotateX(angle);
}

/// A whole screen coming in: slides 28 px from the right, fades in and grows
/// from 0.985 to 1 (500 ms).
class ScreenEntrance extends _Entrance {
  const ScreenEntrance({required super.child, super.key})
    : super(duration: KentaMotion.screen, curve: KentaMotion.screenCurve);

  @override
  State<ScreenEntrance> createState() => _ScreenEntranceState();
}

class _ScreenEntranceState extends _EntranceState<ScreenEntrance> {
  @override
  Widget apply(double t, Widget child) => _fade(
    t,
    Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()
        ..translateByDouble(28 * (1 - t), 0, 0, 1)
        ..scaleByDouble(0.985 + 0.015 * t, 0.985 + 0.015 * t, 1, 1),
      child: child,
    ),
  );
}

/// Titles and amounts: flips up in 3D, from `rotateX(-75°)`, 900 ms.
class FlipIn extends _Entrance {
  const FlipIn({required super.child, super.delay, super.key})
    : super(duration: KentaMotion.flip, curve: KentaMotion.flipCurve);

  @override
  State<FlipIn> createState() => _FlipInState();
}

class _FlipInState extends _EntranceState<FlipIn> {
  @override
  Widget apply(double t, Widget child) => _fade(
    t,
    Transform(
      alignment: Alignment.bottomCenter,
      transform: _tilt(
        perspective: 500,
        dy: 14 * (1 - t),
        angle: -75 * math.pi / 180 * (1 - t),
      ),
      child: child,
    ),
  );
}

/// Elements of a cascade: rise 18 px with a slight tilt (-22° to 0°), 650 ms.
/// Use [RiseIn.staggered] to space several of them by 80 ms.
class RiseIn extends _Entrance {
  const RiseIn({required super.child, super.delay, super.key})
    : super(duration: KentaMotion.rise, curve: KentaMotion.riseCurve);

  /// The [index]-th element of a cascade that starts after [start].
  static RiseIn staggered({
    required Widget child,
    required int index,
    Duration start = Duration.zero,
    Key? key,
  }) => RiseIn(
    delay: start + KentaMotion.stagger * index,
    key: key,
    child: child,
  );

  @override
  State<RiseIn> createState() => _RiseInState();
}

class _RiseInState extends _EntranceState<RiseIn> {
  @override
  Widget apply(double t, Widget child) => _fade(
    t,
    Transform(
      alignment: Alignment.bottomCenter,
      transform: _tilt(
        perspective: 700,
        dy: 18 * (1 - t),
        angle: -22 * math.pi / 180 * (1 - t),
      ),
      child: child,
    ),
  );
}

/// Chips and small cards: scale 0.9 to 1 with a small bounce, 500 ms.
class PopIn extends _Entrance {
  const PopIn({required super.child, super.delay, super.key})
    : super(duration: KentaMotion.pop, curve: KentaMotion.popCurve);

  @override
  State<PopIn> createState() => _PopInState();
}

class _PopInState extends _EntranceState<PopIn> {
  @override
  Widget apply(double t, Widget child) =>
      _fade(t, Transform.scale(scale: 0.9 + 0.1 * t, child: child));
}
