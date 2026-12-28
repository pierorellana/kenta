import 'package:flutter/widgets.dart';

import '../motion/entrances.dart';
import '../theme/kenta_theme.dart';

enum KentaChipKind { positive, negative, neutral }

/// Rounded label such as "Te deben $5.00" (positive) or "Debes $18.75" (negative).
/// Pops in on entrance when [animate] is true.
class KentaChip extends StatelessWidget {
  const KentaChip(
    this.label, {
    this.kind = KentaChipKind.neutral,
    this.animate = false,
    this.delay = Duration.zero,
    super.key,
  });

  final String label;
  final KentaChipKind kind;
  final bool animate;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final palette = theme.palette;
    final (background, foreground) = switch (kind) {
      KentaChipKind.positive => (
        palette.chipPositiveBackground,
        palette.chipPositiveText,
      ),
      KentaChipKind.negative => (
        palette.chipNegativeBackground,
        palette.chipNegativeText,
      ),
      KentaChipKind.neutral => (palette.tint, palette.onTint),
    };
    final chip = DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Text(label, style: theme.text.chip.copyWith(color: foreground)),
      ),
    );
    return animate ? PopIn(delay: delay, child: chip) : chip;
  }
}
