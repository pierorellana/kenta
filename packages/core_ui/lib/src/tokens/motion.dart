import 'package:flutter/widgets.dart';

/// Durations and curves of the prototype's animations.
abstract final class KentaMotion {
  /// A whole screen coming in: slides 28 px, fades, scales 0.985 to 1.
  static const Duration screen = Duration(milliseconds: 500);
  static const Curve screenCurve = Cubic(.2, .8, .2, 1);

  /// Titles and amounts flipping up in 3D.
  static const Duration flip = Duration(milliseconds: 900);
  static const Curve flipCurve = Cubic(.2, .9, .2, 1);

  /// Elements rising in a cascade.
  static const Duration rise = Duration(milliseconds: 650);
  static const Curve riseCurve = Cubic(.2, .8, .2, 1);

  /// Delay between consecutive elements of a cascade.
  static const Duration stagger = Duration(milliseconds: 80);

  /// Chips and small cards popping in, with a small bounce.
  static const Duration pop = Duration(milliseconds: 500);
  static const Curve popCurve = Cubic(.3, 1.4, .5, 1);

  /// Buttons and rows sink to 0.97 when pressed.
  static const Duration press = Duration(milliseconds: 150);
  static const double pressScale = 0.97;

  /// The pill of the Gastos/Saldos selector.
  static const Duration segment = Duration(milliseconds: 450);
  static const Curve segmentCurve = Cubic(.2, .8, .2, 1);

  /// Colour and fill of the payment and split circles.
  static const Duration ring = Duration(milliseconds: 250);

  /// Fade of a row that was marked as paid.
  static const Duration rowFade = Duration(milliseconds: 300);

  /// Logo floating up and down 6 px, a full cycle every 4 seconds.
  static const Duration floatCycle = Duration(seconds: 4);
  static const double floatDistance = 6;

  /// Glow behind the header drifting, a full cycle every 9 seconds.
  static const Duration glowCycle = Duration(seconds: 9);

  /// Whether the system asks to reduce motion ("reducir movimiento").
  ///
  /// When true, every entrance and loop shows its final state straight away.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}
