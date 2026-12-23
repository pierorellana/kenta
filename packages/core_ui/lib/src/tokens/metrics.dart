import 'package:flutter/painting.dart';

import 'palette.dart';

/// Sizes taken from the prototype.
abstract final class KentaMetrics {
  /// Corner radius of cards.
  static const double cardRadius = 16;

  /// Smallest touch target (Apple HIG and Material both ask for 44).
  static const double minTarget = 44;

  /// Height of the primary and secondary buttons (pill).
  static const double buttonHeight = 52;

  /// Height of the hero button of Welcome and Paywall.
  static const double heroButtonHeight = 56;
  static const double circleButton = 44;
  static const double screenPadding = 20;

  /// Gradient stops, as a fraction of the screen height: a light band at the
  /// top (about 18 %; 24 % on Welcome and Paywall).
  static const List<double> gradientStops = [0, 0.06, 0.18];
  static const List<double> gradientHeroStops = [0, 0.08, 0.24];

  static const double glowSize = 240;

  /// Soft two-layer shadow of cards.
  static List<BoxShadow> cardShadows(KentaPalette palette) => [
    BoxShadow(
      color: palette.isDark ? const Color(0x40000000) : const Color(0x0D2B1C33),
      offset: const Offset(0, 1),
      blurRadius: 2,
    ),
    BoxShadow(
      color: palette.isDark ? const Color(0x66000000) : const Color(0x332B1C33),
      offset: const Offset(0, 12),
      blurRadius: 28,
      spreadRadius: -16,
    ),
  ];

  /// Shadow under the primary button.
  static List<BoxShadow> buttonShadows(KentaPalette palette) => [
    BoxShadow(
      color: palette.buttonShadow,
      offset: const Offset(0, 14),
      blurRadius: 26,
      spreadRadius: -14,
    ),
  ];
}
