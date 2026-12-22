import 'package:flutter/widgets.dart';

import '../motion/pressable.dart';
import '../theme/kenta_theme.dart';
import '../tokens/motion.dart';

/// Two or more options in a pill-shaped track; a white pill slides under the
/// selected one (450 ms, instant with "reduce motion").
class SegmentedControl extends StatelessWidget {
  const SegmentedControl({
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    super.key,
  }) : assert(labels.length >= 2);

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final palette = theme.palette;
    final reduced = KentaMotion.reduced(context);
    final count = labels.length;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.segmentTrack,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Stack(
          children: [
            Positioned.fill(
              child: ExcludeSemantics(
                child: AnimatedAlign(
                  duration: reduced ? Duration.zero : KentaMotion.segment,
                  curve: KentaMotion.segmentCurve,
                  alignment: Alignment(
                    count == 1 ? 0 : -1 + 2 * selectedIndex / (count - 1),
                    0,
                  ),
                  child: FractionallySizedBox(
                    widthFactor: 1 / count,
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: palette.segmentPill,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1F000000),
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
            Row(
              children: [
                for (var i = 0; i < count; i++)
                  Expanded(
                    child: Pressable(
                      onTap: () => onChanged(i),
                      semanticLabel: labels[i],
                      selected: i == selectedIndex,
                      minSize: 40,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Text(
                            labels[i],
                            style: theme.text.segment.copyWith(
                              fontWeight: i == selectedIndex
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: i == selectedIndex
                                  ? palette.text
                                  : palette.textOnGradient,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
