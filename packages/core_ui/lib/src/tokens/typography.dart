import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/painting.dart';

import 'palette.dart';

/// Text styles of the app.
///
/// Two bundled families (the app is offline and never downloads fonts):
/// **Roboto** for everything you read and tap, and **Noto Serif** for the
/// display text: screen titles and the big amounts.
@immutable
class KentaTextStyles {
  const KentaTextStyles(this.palette);

  final KentaPalette palette;

  static const String _sans = 'Roboto';
  static const String _serif = 'NotoSerif';

  TextStyle _base(
    double size,
    FontWeight weight,
    Color color, {
    double? height,
    double letterSpacingEm = 0,
    bool serif = false,
  }) => TextStyle(
    fontFamily: serif ? _serif : _sans,
    package: 'core_ui',
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacingEm * size,
    // No shadow on titles or amounts. Only cards and buttons have shadows.
    shadows: const <Shadow>[],
    decoration: TextDecoration.none,
  );

  /// Screen title, 34 px semibold serif.
  TextStyle get largeTitle => _base(
    34,
    FontWeight.w600,
    palette.text,
    height: 1.15,
    letterSpacingEm: -0.01,
    serif: true,
  );

  /// Smaller title used by Paywall, 32 px semibold serif.
  TextStyle get title => _base(
    32,
    FontWeight.w600,
    palette.text,
    height: 1.15,
    letterSpacingEm: -0.01,
    serif: true,
  );

  /// Highlighted amount, 48 px semibold serif.
  TextStyle get amountHero => _base(
    48,
    FontWeight.w600,
    palette.text,
    height: 1.1,
    letterSpacingEm: -0.02,
    serif: true,
  );

  /// Price on the Paywall, 42 px semibold serif.
  TextStyle get amountPrice => _base(
    42,
    FontWeight.w600,
    palette.text,
    height: 1.1,
    letterSpacingEm: -0.02,
    serif: true,
  );

  /// Amount inside a card ("Total del grupo"), 24 px semibold serif.
  TextStyle get amountCard => _base(
    24,
    FontWeight.w600,
    palette.text,
    letterSpacingEm: -0.01,
    serif: true,
  );

  /// "Te deben $5.00" card headline, 28 px semibold serif.
  TextStyle get amountBalance => _base(
    28,
    FontWeight.w600,
    palette.accentText,
    letterSpacingEm: -0.01,
    serif: true,
  );

  /// Navigation bar title, 17 px semibold.
  TextStyle get navTitle => _base(17, FontWeight.w600, palette.text);

  /// Plain 17 px text (inputs, bodies).
  TextStyle get body => _base(17, FontWeight.w400, palette.text);

  /// Lead paragraph under a hero title, 17 px.
  TextStyle get lead => _base(17, FontWeight.w400, palette.text, height: 1.45);

  /// Row title, 16 px semibold.
  TextStyle get rowTitle => _base(16, FontWeight.w600, palette.text);

  /// Row label, 16 px medium.
  TextStyle get rowLabel => _base(16, FontWeight.w500, palette.text);

  /// Secondary line, 13 px.
  TextStyle get caption => _base(13, FontWeight.w400, palette.textSecondary);

  /// Subtitle under a title, 15 px.
  TextStyle get subtitle => _base(15, FontWeight.w400, palette.textOnGradient);

  /// Small helper text, 12 px.
  TextStyle get small => _base(12, FontWeight.w400, palette.textSecondary);

  /// SECTION HEADER: 13 px, upper case, 0.04 em tracking.
  TextStyle get sectionHeader =>
      _base(13, FontWeight.w400, palette.textSecondary, letterSpacingEm: 0.04);

  /// Chips, 13 px semibold.
  TextStyle get chip => _base(13, FontWeight.w600, palette.text);

  /// Button label, 17 px semibold.
  TextStyle get button => _base(17, FontWeight.w600, palette.onBrand);

  /// Text-button / link, 15 px medium.
  TextStyle get link => _base(15, FontWeight.w500, palette.accentText);

  /// Segmented control labels, 14 px.
  TextStyle get segment => _base(14, FontWeight.w500, palette.textOnGradient);

  /// Avatar initial.
  TextStyle avatar(double size, Color color) =>
      _base(size, FontWeight.w600, color);
}
