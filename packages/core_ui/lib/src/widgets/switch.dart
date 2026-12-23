import 'package:flutter/widgets.dart';

import '../motion/pressable.dart';
import '../theme/kenta_theme.dart';
import '../tokens/motion.dart';

/// On/off switch in iOS style (51 x 31), 44 px to touch. The row that holds
/// it should give it [semanticLabel] (what it switches).
class KentaSwitch extends StatelessWidget {
  const KentaSwitch({
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    super.key,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.kenta.palette;
    final reduced = KentaMotion.reduced(context);
    final duration = reduced ? Duration.zero : KentaMotion.ring;
    final onTap = onChanged == null ? null : () => onChanged!(!value);
    // A switch is announced as on / off, not as "selected".
    return Semantics(
      label: semanticLabel,
      toggled: value,
      enabled: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        child: Center(
          widthFactor: 1,
          child: AnimatedContainer(
            duration: duration,
            width: 51,
            height: 31,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: value ? palette.brandMoss : palette.segmentTrack,
            ),
            child: AnimatedAlign(
              duration: duration,
              curve: Curves.easeOut,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: SizedBox.square(
                dimension: 27,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    // On titanium (on) the knob is indigo; off, it is light.
                    color: value && palette.isDark
                        ? palette.onBrand
                        : const Color(0xFFFFFFFF),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 3,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
