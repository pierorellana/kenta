import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../tokens/motion.dart';

/// What [KentaThemeReveal] offers to the screens below it.
abstract interface class KentaThemeRevealHandle {
  /// Takes a picture of the screen as it is **now**. Call it right before
  /// changing the theme: the old picture stays on top and a circle that grows
  /// from [origin] (global coordinates) uncovers the new theme under it.
  /// Does nothing with "reduce motion", while another reveal runs or if the
  /// picture cannot be taken.
  Future<void> capture(Offset origin);
}

/// Circle reveal for theme changes. Place it above the navigator, below
/// `KentaTheme`.
class KentaThemeReveal extends StatefulWidget {
  const KentaThemeReveal({required this.child, super.key});

  final Widget child;

  /// How long the circle takes to cover the screen.
  static const Duration duration = Duration(milliseconds: 650);

  static KentaThemeRevealHandle? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_RevealScope>()?.handle;

  @override
  State<KentaThemeReveal> createState() => _KentaThemeRevealState();
}

class _KentaThemeRevealState extends State<KentaThemeReveal>
    with SingleTickerProviderStateMixin
    implements KentaThemeRevealHandle {
  final GlobalKey _boundary = GlobalKey();
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: KentaThemeReveal.duration)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) _clear();
        });

  ui.Image? _old;
  Offset _origin = Offset.zero;

  void _clear() {
    _old?.dispose();
    if (mounted) setState(() => _old = null);
  }

  @override
  Future<void> capture(Offset origin) async {
    if (!mounted || _old != null || KentaMotion.reduced(context)) return;
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final box = context.findRenderObject();
    final boundary = _boundary.currentContext?.findRenderObject();
    if (box is! RenderBox || boundary is! RenderRepaintBoundary) return;
    try {
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      if (!mounted) {
        image.dispose();
        return;
      }
      setState(() {
        _old = image;
        _origin = box.globalToLocal(origin);
      });
      unawaited(_controller.forward(from: 0));
    } on Object {
      // No picture, no animation: the theme still changes.
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _old?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final old = _old;
    return _RevealScope(
      handle: this,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(key: _boundary, child: widget.child),
          if (old != null)
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) => CustomPaint(
                      painter: _RevealPainter(
                        image: old,
                        origin: _origin,
                        progress: Curves.easeInOutCubic.transform(
                          _controller.value,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RevealScope extends InheritedWidget {
  const _RevealScope({required this.handle, required super.child});

  final KentaThemeRevealHandle handle;

  @override
  bool updateShouldNotify(_RevealScope oldWidget) => false;
}

/// Paints the old picture everywhere except inside the growing circle.
class _RevealPainter extends CustomPainter {
  const _RevealPainter({
    required this.image,
    required this.origin,
    required this.progress,
  });

  final ui.Image image;
  final Offset origin;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final full = Offset.zero & size;
    // Farthest corner: the circle must end covering the whole screen.
    final reach = [
      full.topLeft,
      full.topRight,
      full.bottomLeft,
      full.bottomRight,
    ].map((corner) => (corner - origin).distance).reduce(math.max);
    final hole = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(full)
      ..addOval(Rect.fromCircle(center: origin, radius: reach * progress));
    canvas
      ..save()
      ..clipPath(hole)
      ..drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        full,
        Paint()..filterQuality = FilterQuality.low,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_RevealPainter old) =>
      old.progress != progress || old.image != image || old.origin != origin;
}
