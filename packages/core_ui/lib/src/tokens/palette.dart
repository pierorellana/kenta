import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Colour set of the app, built on three colours:
///
/// * plum `#2B1C33` (about 60%: the light theme's buttons and avatars, and
///   accents in the dark one),
/// * titanium silk `#D9D3CC` (about 30%: text, buttons and highlights in the
///   dark theme; the header and surfaces in the light one),
/// * night indigo `#1E1830` (about 10%: text on titanium, toasts, avatars).
///
/// [KentaPalette.dark] is the main look; [KentaPalette.light] is the same
/// identity turned around. Values are documented in `docs/decisiones.md`.
@immutable
class KentaPalette {
  const KentaPalette({
    required this.brightness,
    required this.brandDeep,
    required this.brandMoss,
    required this.onBrand,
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

  /// Night indigo (`#1E1830`): toasts and the darkest details.
  final Color brandDeep;

  /// The primary fill: buttons, checked rings, selected pills, the switch.
  /// Titanium in the dark theme, plum in the light one.
  final Color brandMoss;

  /// What is drawn on top of [brandMoss] (button label, check mark).
  final Color onBrand;

  /// Titanium (`#D9D3CC`): text and icons over [brandDeep].
  final Color cream;
  final Color background;

  /// Header gradient of normal screens: three colours, at 0, 150 and 330 px.
  final List<Color> gradient;

  /// Header gradient of Welcome and Paywall: at 0, 240 and 430 px.
  final List<Color> gradientHero;

  /// Centre colour of the soft glow that drifts behind the header.
  final Color glow;

  /// Soft tint for avatars, tags and secondary buttons.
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

  /// The palette for what is drawn **on** a card. Light theme: the same one.
  /// Dark theme: the cards are titanium, so their content is dark (indigo
  /// text, plum buttons); use it through `KentaCardTheme`.
  KentaPalette get onCard => isDark ? _onTitaniumCard : this;

  static const KentaPalette _onTitaniumCard = KentaPalette(
    brightness: Brightness.light,
    brandDeep: Color(0xFF1E1830),
    brandMoss: Color(0xFF2B1C33),
    onBrand: Color(0xFFD9D3CC),
    cream: Color(0xFFD9D3CC),
    background: Color(0xFFD9D3CC),
    gradient: [Color(0xFFD9D3CC), Color(0xFFD9D3CC), Color(0xFFD9D3CC)],
    gradientHero: [Color(0xFFD9D3CC), Color(0xFFD9D3CC), Color(0xFFD9D3CC)],
    glow: Color(0x00000000),
    mint: Color(0xFFC8BDD2),
    onMint: Color(0xFF2B1C33),
    card: Color(0xFFD9D3CC),
    cardBorder: Color(0xFFC7BFB5),
    divider: Color(0xFFC4BBB0),
    positive: Color(0xFF1F5C3A),
    chipPositiveBackground: Color(0x99FFFFFF),
    chipPositiveText: Color(0xFF1F5C3A),
    negative: Color(0xFF9E3425),
    chipNegativeBackground: Color(0xFFEBCFC6),
    chipNegativeText: Color(0xFF8A2C1F),
    text: Color(0xFF1E1830),
    textSecondary: Color(0xFF4A4052),
    textOnGradient: Color(0xFF3A3040),
    accentText: Color(0xFF4B2D5C),
    segmentTrack: Color(0xFFC9C1B7),
    segmentPill: Color(0xFFF1EDE8),
    glass: Color(0x66FFFFFF),
    chevron: Color(0xFF6B6070),
    ringBorder: Color(0xFF5E5364),
    placeholder: Color(0xFF574D5E),
    buttonShadow: Color(0xB32B1C33),
    avatarSage: (background: Color(0xFFBFB2C9), foreground: Color(0xFF2B1C33)),
    avatarBlue: (background: Color(0xFF2B1C33), foreground: Color(0xFFD9D3CC)),
  );

  static const KentaPalette light = KentaPalette(
    brightness: Brightness.light,
    brandDeep: Color(0xFF1E1830),
    brandMoss: Color(0xFF2B1C33),
    onBrand: Color(0xFFD9D3CC),
    cream: Color(0xFFD9D3CC),
    background: Color(0xFFF5F2EF),
    gradient: [Color(0xFFD0C7BC), Color(0xFFE4DED7), Color(0xFFF5F2EF)],
    gradientHero: [Color(0xFFC4B9AD), Color(0xFFE2DBD3), Color(0xFFF5F2EF)],
    glow: Color(0x33C3A8D6),
    mint: Color(0xFFE6DFEA),
    onMint: Color(0xFF2B1C33),
    card: Color(0xFFFDFCFB),
    cardBorder: Color(0xFFE2DCD5),
    divider: Color(0xFFE6E1DB),
    positive: Color(0xFF2A6F47),
    chipPositiveBackground: Color(0xCCFFFFFF), // white at 80%
    chipPositiveText: Color(0xFF1F5C3A),
    negative: Color(0xFFB3402F),
    chipNegativeBackground: Color(0xFFF9E4DD),
    chipNegativeText: Color(0xFF9E3425),
    text: Color(0xFF1E1830),
    textSecondary: Color(0xFF51475A),
    textOnGradient: Color(0xFF3A3040),
    accentText: Color(0xFF4B2D5C),
    segmentTrack: Color(0xFFE4DED8),
    segmentPill: Color(0xFFFFFFFF),
    glass: Color(0x99FFFFFF), // white at 60%
    chevron: Color(0xFF8E8493),
    ringBorder: Color(0xFF8E8493),
    placeholder: Color(0xFF6F6575),
    buttonShadow: Color(0xB32B1C33), // plum at 70%
    avatarSage: (background: Color(0xFFE3DCE6), foreground: Color(0xFF2B1C33)),
    avatarBlue: (background: Color(0xFFD9D3CC), foreground: Color(0xFF1E1830)),
  );

  /// The main look: plum background and cards, titanium text and buttons,
  /// indigo for what sits on titanium. Links use a lilac tint of the plum so
  /// they stand out from the text.
  static const KentaPalette dark = KentaPalette(
    brightness: Brightness.dark,
    brandDeep: Color(0xFF1E1830),
    brandMoss: Color(0xFFD9D3CC),
    onBrand: Color(0xFF1E1830),
    cream: Color(0xFFD9D3CC),
    background: Color(0xFF17191D),
    gradient: [Color(0xFF3A2748), Color(0xFF2B1C33), Color(0xFF17191D)],
    gradientHero: [Color(0xFF422D52), Color(0xFF2B1C33), Color(0xFF17191D)],
    glow: Color(0x1FB393C9), // lilac at 12%
    mint: Color(0xFF3A2A4B),
    onMint: Color(0xFFD9D3CC),
    card: Color(0xFFD9D3CC), // titanium cards; their content uses [onCard]
    cardBorder: Color(0xFFC7BFB5),
    divider: Color(0xFF36283F),
    positive: Color(0xFF7ED6A3),
    chipPositiveBackground: Color(0x1FFFFFFF), // white at 12%
    chipPositiveText: Color(0xFF9BE0B8),
    negative: Color(0xFFFF9C8A),
    chipNegativeBackground: Color(0xFF4A2530),
    chipNegativeText: Color(0xFFFFB5A6),
    text: Color(0xFFD9D3CC),
    textSecondary: Color(0xFFB1A8B4),
    textOnGradient: Color(0xFFD2CAD4),
    accentText: Color(0xFFF0EBE4),
    segmentTrack: Color(0xFF0E1013),
    segmentPill: Color(0xFF4A3763),
    glass: Color(0x24D9D3CC), // titanium at 14%
    chevron: Color(0xFF9A8FA0),
    ringBorder: Color(0xFFA095A6),
    placeholder: Color(0xFFA89DAE),
    buttonShadow: Color(0xB3000000),
    avatarSage: (background: Color(0xFF4B3A5A), foreground: Color(0xFFE3DDE6)),
    avatarBlue: (background: Color(0xFF3A2A4B), foreground: Color(0xFFD9D3CC)),
  );
}
