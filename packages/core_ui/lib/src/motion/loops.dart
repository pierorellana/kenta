import 'package:flutter/widgets.dart';

import '../tokens/motion.dart';

/// Floats its child up and down by [KentaMotion.floatDistance] px, one cycle
/// every 4 seconds. Still when the system asks to reduce motion.
class Floating extends StatefulWidget {
  const Floating({required this.child, super.key});

  final Widget child;

  @override
  State<Floating> createState() => _FloatingState();
}

class _FloatingState extends State<Floating>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = KentaMotion.reduced(context);
    if (reduced) {
      _controller?.dispose();
      _controller = null;
      _started = false;
      return;
    }
    if (_started) return;
    _started = true;
    // Half a cycle up, half a cycle down.
    _controller = AnimationController(
      vsync: this,
      duration: KentaMotion.floatCycle ~/ 2,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return widget.child;
    final curved = CurvedAnimation(parent: controller, curve: Curves.easeInOut);
    return AnimatedBuilder(
      animation: curved,
      child: widget.child,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, -KentaMotion.floatDistance * curved.value),
        child: child,
      ),
    );
  }
}

/// Drifts and breathes its child (the green glow behind the header): moves to
/// (18, 14) and grows to 1.08 and back, one cycle every 9 seconds.
class Drifting extends StatefulWidget {
  const Drifting({required this.child, super.key});

  final Widget child;

  @override
  State<Drifting> createState() => _DriftingState();
}

class _DriftingState extends State<Drifting>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = KentaMotion.reduced(context);
    if (reduced) {
      _controller?.dispose();
      _controller = null;
      _started = false;
      return;
    }
    if (_started) return;
    _started = true;
    _controller = AnimationController(
      vsync: this,
      duration: KentaMotion.glowCycle ~/ 2,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return RepaintBoundary(child: widget.child);
    final curved = CurvedAnimation(parent: controller, curve: Curves.easeInOut);
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: curved,
        child: widget.child,
        builder: (context, child) => Transform.translate(
          offset: Offset(18 * curved.value, 14 * curved.value),
          child: Transform.scale(scale: 1 + 0.08 * curved.value, child: child),
        ),
      ),
    );
  }
}
