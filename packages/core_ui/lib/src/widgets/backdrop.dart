import 'package:flutter/widgets.dart';

import '../motion/loops.dart';
import '../theme/kenta_theme.dart';
import '../tokens/metrics.dart';

/// Which header gradient to paint.
enum KentaBackdropStyle {
  /// Normal screens: a band of about 18 % of the height.
  standard,

  /// Welcome and Paywall: a band of about 24 % of the height.
  hero,
}

/// The light gradient band at the top that fades into the background, with a
/// faint glow that drifts at the top right. Fills its parent and ignores touches.
class KentaBackdrop extends StatelessWidget {
  const KentaBackdrop({this.style = KentaBackdropStyle.standard, super.key});

  final KentaBackdropStyle style;

  @override
  Widget build(BuildContext context) {
    final palette = context.kenta.palette;
    final hero = style == KentaBackdropStyle.hero;
    final colors = hero ? palette.gradientHero : palette.gradient;
    final stops = hero
        ? KentaMetrics.gradientHeroStops
        : KentaMetrics.gradientStops;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final fractions = stops;
            return Stack(
              clipBehavior: Clip.hardEdge,
              fit: StackFit.expand,
              children: [
                ColoredBox(color: palette.background),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: colors,
                      stops: fractions,
                    ),
                  ),
                ),
                Positioned(
                  top: -110,
                  right: -70,
                  width: KentaMetrics.glowSize,
                  height: KentaMetrics.glowSize,
                  child: Drifting(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [palette.glow, palette.glow.withAlpha(0)],
                          stops: const [0, .7],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
