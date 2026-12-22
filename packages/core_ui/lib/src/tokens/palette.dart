import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Colour set of the app. [KentaPalette.light] is the prototype, exactly;
/// [KentaPalette.dark] is derived from it (values documented in
/// `docs/decisiones.md`).
@immutable
class KentaPalette {
  const KentaPalette({
    required this.brightness,
    required this.brandDeep,
    required this.brandMoss,
    required this.cream,
    required this.background,
    required this.gradient,
    required this.gradientHero,
    required this.glow,
    required this.mint,
    required this.onMint,
    required this.card,
    required this.cardBorder,
    required this.divider,
    required this.positive,
    required this.chipPositiveBackground,
    required this.chipPositiveText,
    required this.negative,
    required this.chipNegativeBackground,
    required this.chipNegativeText,
    required this.text,
    required this.textSecondary,
    required this.textOnGradient,
    required this.accentText,
    required this.segmentTrack,
    required this.segmentPill,
    required this.glass,
    required this.chevron,
    required this.ringBorder,
    required this.placeholder,
    required this.buttonShadow,
    required this.avatarSage,
    required this.avatarBlue,
  });

  final Brightness brightness;

  /// Deep green: brand text and dark surfaces (`#283B32`).
  final Color brandDeep;

  /// Moss green: accent and primary buttons (`#40584A`).
  final Color brandMoss;

  /// Cream: details and text over green (`#ECE6DC`).
  final Color cream;
  final Color background;

  /// Header gradient of normal screens: three colours, at 0, 150 and 330 px.
  final List<Color> gradient;

  /// Header gradient of Welcome and Paywall: at 0, 240 and 430 px.
  final List<Color> gradientHero;

  /// Centre colour of the soft glow that drifts behind the header.
  final Color glow;

  /// Light mint: avatars, tags and secondary buttons (`#E3EEE6`).
  final Color mint;
  final Color onMint;
  final Color card;
  final Color cardBorder;
  final Color divider;
  final Color positive;
  final Color chipPositiveBackground;
  final Color chipPositiveText;
  final Color negative;
  final Color chipNegativeBackground;
  final Color chipNegativeText;
  final Color text;
  final Color textSecondary;

  /// Text that sits on top of the header gradient.
  final Color textOnGradient;

  /// Colour of links and text-buttons (the accent, readable on [background]).
  final Color accentText;
  final Color segmentTrack;
  final Color segmentPill;

  /// Translucent fill of the round 44 px buttons.
  final Color glass;
  final Color chevron;
  final Color ringBorder;
  final Color placeholder;
  final Color buttonShadow;
  final ({Color background, Color foreground}) avatarSage;
  final ({Color background, Color foreground}) avatarBlue;

  bool get isDark => brightness == Brightness.dark;

  static const KentaPalette light = KentaPalette(
    brightness: Brightness.light,
    brandDeep: Color(0xFF283B32),
    brandMoss: Color(0xFF40584A),
    cream: Color(0xFFECE6DC),
    background: Color(0xFFFFFFFF),
    gradient: [Color(0xFFD9EBDC), Color(0xFFE8F3E8), Color(0xFFFFFFFF)],
    gradientHero: [Color(0xFFD4E8D8), Color(0xFFE8F3E8), Color(0xFFFFFFFF)],
    glow: Color(0x8096D0A8), // rgba(150,208,168,.5)
    mint: Color(0xFFE3EEE6),
    onMint: Color(0xFF283B32),
    card: Color(0xFFFFFFFF),
    cardBorder: Color(0xFFE4EBE5),
    divider: Color(0xFFE7EDE8),
    positive: Color(0xFF2A6F47),
    chipPositiveBackground: Color(0xCCFFFFFF), // white at 80%
    chipPositiveText: Color(0xFF1F5C3A),
    negative: Color(0xFFB3402F),
    chipNegativeBackground: Color(0xFFF9E4DD),
    chipNegativeText: Color(0xFF9E3425),
    text: Color(0xFF1C1C1E),
    textSecondary: Color(0xFF636366),
    textOnGradient: Color(0xFF3A3A3C),
    accentText: Color(0xFF40584A),
    segmentTrack: Color(0xFFDCEADF),
    segmentPill: Color(0xFFFFFFFF),
    glass: Color(0x99FFFFFF), // white at 60%
    chevron: Color(0xFF8E8E93),
    ringBorder: Color(0xFF8E8E93),
    placeholder: Color(0xFF6B6B70),
    buttonShadow: Color(0xB3283B32), // rgba(40,59,50,.7)
    avatarSage: (background: Color(0xFFDFE8E1), foreground: Color(0xFF283B32)),
    avatarBlue: (background: Color(0xFFE1E8F0), foreground: Color(0xFF34445C)),
  );

  /// Dark theme: almost-black green background, cards one step lighter and the
  /// same moss accent. Text links use a lighter tint because the moss green
  /// alone is too dark to read on a dark background.
  static const KentaPalette dark = KentaPalette(
    brightness: Brightness.dark,
    brandDeep: Color(0xFF283B32),
    brandMoss: Color(0xFF40584A),
    cream: Color(0xFFECE6DC),
    background: Color(0xFF0D1511),
    gradient: [Color(0xFF1A2D23), Color(0xFF122119), Color(0xFF0D1511)],
    gradientHero: [Color(0xFF1E3629), Color(0xFF132419), Color(0xFF0D1511)],
    glow: Color(0x475AA078), // rgba(90,160,120,.28)
    mint: Color(0xFF22342A),
    onMint: Color(0xFFCFE3D6),
    card: Color(0xFF17231D),
    cardBorder: Color(0xFF25362D),
    divider: Color(0xFF22312A),
    positive: Color(0xFF5FC28D),
    chipPositiveBackground: Color(0x1AFFFFFF), // white at 10%
    chipPositiveText: Color(0xFF8FD6AE),
    negative: Color(0xFFFF8F78),
    chipNegativeBackground: Color(0xFF3A211B),
    chipNegativeText: Color(0xFFFFB3A3),
    text: Color(0xFFF1F4F1),
    textSecondary: Color(0xFFA3AFA8),
    textOnGradient: Color(0xFFD3DCD6),
    accentText: Color(0xFF9CC7AC),
    segmentTrack: Color(0xFF1F2E26),
    segmentPill: Color(0xFF33463C),
    glass: Color(0x24FFFFFF), // white at 14%
    chevron: Color(0xFF6F7C75),
    ringBorder: Color(0xFF7A877F),
    placeholder: Color(0xFF8A968F),
    buttonShadow: Color(0xB3000000),
    avatarSage: (background: Color(0xFF2A3C32), foreground: Color(0xFFCFE3D6)),
    avatarBlue: (background: Color(0xFF263444), foreground: Color(0xFFC3D2E6)),
  );
}
