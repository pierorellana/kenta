import 'package:flutter/widgets.dart';

import '../tokens/metrics.dart';
import '../tokens/motion.dart';

/// Something you can tap: sinks to 0.97 while pressed (150 ms).
///
/// * Always at least 44 x 44 logical pixels to touch.
/// * Exposes itself to screen readers as a button with [semanticLabel] (or the
///   text of its [child] when no label is given).
/// * [onTap] null means disabled: no feedback and announced as disabled.
class Pressable extends StatefulWidget {
  const Pressable({
    required this.child,
    required this.onTap,
    this.semanticLabel,
    this.selected,
    this.minSize = KentaMetrics.minTarget,
    this.behavior = HitTestBehavior.opaque,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;

  /// For toggles: announced as selected or not. `null` for plain buttons.
  final bool? selected;
  final double minSize;
  final HitTestBehavior behavior;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool value) {
    if (_down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final reduced = KentaMotion.reduced(context);
    Widget content = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: widget.minSize,
        minWidth: widget.minSize,
      ),
      child: widget.child,
    );
    content = AnimatedScale(
      scale: _down && enabled && !reduced ? KentaMotion.pressScale : 1,
      duration: reduced ? Duration.zero : KentaMotion.press,
      curve: Curves.easeOut,
      child: content,
    );
    return Semantics(
      button: true,
      enabled: enabled,
      selected: widget.selected,
      label: widget.semanticLabel,
      onTap: widget.onTap,
      container: true,
      excludeSemantics: widget.semanticLabel != null,
      child: GestureDetector(
        // The Semantics above already carries the tap; a second node from the
        // detector would split the label from the action.
        excludeFromSemantics: true,
        behavior: widget.behavior,
        onTapDown: enabled ? (_) => _set(true) : null,
        onTapUp: enabled ? (_) => _set(false) : null,
        onTapCancel: enabled ? () => _set(false) : null,
        onTap: widget.onTap,
        child: content,
      ),
    );
  }
}
