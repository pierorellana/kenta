import 'package:flutter/widgets.dart';

import '../icons/kenta_icon.dart';
import '../motion/pressable.dart';
import '../theme/kenta_theme.dart';
import '../tokens/metrics.dart';
import '../tokens/motion.dart';

/// One slot of a [KentaBottomBar].
class KentaBarItem {
  const KentaBarItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.prominent = false,
  });

  final KentaIcon icon;

  /// Shown under the icon and spoken by screen readers.
  final String label;
  final VoidCallback? onTap;
  final bool selected;

  /// The main action of the screen: a filled round button with no visible
  /// label (the label is still spoken).
  final bool prominent;
}

/// Navigation bar pinned at the bottom, where the thumb rests: tabs, a way
/// back and the main action of a screen in one row. Every slot is at least
/// 56 px tall and shares the width equally.
class KentaBottomBar extends StatelessWidget {
  const KentaBottomBar({required this.items, super.key});

  final List<KentaBarItem> items;

  @override
  Widget build(BuildContext context) {
    final palette = context.kenta.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: palette.cardBorder),
        boxShadow: KentaMetrics.cardShadows(palette),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Row(
          children: [
            for (final item in items) Expanded(child: _Slot(item: item)),
          ],
        ),
      ),
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({required this.item});

  final KentaBarItem item;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final palette = theme.palette;
    final reduced = KentaMotion.reduced(context);
    if (item.prominent) {
      return Pressable(
        onTap: item.onTap,
        semanticLabel: item.label,
        minSize: 56,
        child: Center(
          heightFactor: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: palette.brandMoss,
              shape: BoxShape.circle,
              boxShadow: KentaMetrics.buttonShadows(palette),
            ),
            child: SizedBox.square(
              dimension: 52,
              child: Center(
                child: KentaIconView(
                  item.icon,
                  color: palette.onBrand,
                  size: 24,
                ),
              ),
            ),
          ),
        ),
      );
    }
    final color = item.selected ? palette.text : palette.textSecondary;
    return Pressable(
      onTap: item.onTap,
      semanticLabel: item.label,
      selected: item.selected,
      minSize: 56,
      child: Center(
        heightFactor: 1,
        child: AnimatedContainer(
          duration: reduced ? Duration.zero : KentaMotion.segment,
          curve: KentaMotion.segmentCurve,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: item.selected ? palette.mint : const Color(0x00000000),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              KentaIconView(item.icon, color: color, size: 22),
              const SizedBox(height: 2),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 64),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.label,
                    maxLines: 1,
                    style: theme.text.small.copyWith(
                      fontSize: 11,
                      color: color,
                      fontWeight: item.selected
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
