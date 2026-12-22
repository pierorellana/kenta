import 'package:flutter/widgets.dart';

import '../motion/loops.dart';
import '../theme/kenta_theme.dart';
import '../tokens/metrics.dart';

/// Which header gradient to paint.
enum KentaBackdropStyle {
  /// Normal screens: stops at 0, 150 and 330 px.
  standard,

  /// Welcome and Paywall: stops at 0, 240 and 430 px.
  hero,
}

/// The green gradient that fades into the background, with a soft glow that
/// drifts at the top right. Fills its parent and ignores touches.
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
            final height = constraints.maxHeight.isFinite
                ? constraints.maxHeight
                : stops.last;
            // Stops are in pixels in the prototype; convert to fractions.
            final fractions = [
              for (final s in stops) (s / height).clamp(0.0, 1.0),
            ];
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
                  top: -90,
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
