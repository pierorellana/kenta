import 'package:flutter/widgets.dart';

import '../icons/kenta_icon.dart';
import '../motion/pressable.dart';
import '../theme/kenta_theme.dart';
import '../tokens/motion.dart';

/// Round check used to mark a payment as done or to pick a person in a split.
/// 24 px (26 in lists) drawn, 44 px to touch. Fills in 250 ms.
class CheckRing extends StatelessWidget {
  const CheckRing({
    required this.checked,
    required this.onChanged,
    required this.semanticLabel,
    this.size = 26,
    super.key,
  });

  final bool checked;

  /// Called with the new value. Null disables it.
  final ValueChanged<bool>? onChanged;

  /// What it marks ("Carla paga a Ana $39.00"): the state is announced apart.
  final String semanticLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final palette = theme.palette;
    final reduced = KentaMotion.reduced(context);
    return Pressable(
      onTap: onChanged == null ? null : () => onChanged!(!checked),
      semanticLabel: semanticLabel,
      selected: checked,
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: AnimatedContainer(
          duration: reduced ? Duration.zero : KentaMotion.ring,
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: checked ? palette.brandMoss : const Color(0x00000000),
            border: Border.all(
              color: checked ? palette.brandMoss : palette.ringBorder,
              width: 2,
            ),
          ),
          child: checked
              ? KentaIconView(
                  KentaIcon.check,
                  color: const Color(0xFFFFFFFF),
                  size: size * 0.52,
                  strokeWidth: 3.4,
                )
              : null,
        ),
      ),
    );
  }
}
