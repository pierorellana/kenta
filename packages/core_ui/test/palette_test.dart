import 'package:core_ui/core_ui.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

/// WCAG contrast ratio between two opaque colours.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// [top] (maybe translucent) painted over the opaque [bottom].
Color over(Color top, Color bottom) => Color.alphaBlend(top, bottom);

void main() {
  test('the three brand colours are exact', () {
    const plum = Color(0xFF2B1C33);
    const titanium = Color(0xFFD9D3CC);
    const indigo = Color(0xFF1E1830);
    const d = KentaPalette.dark;
    expect(d.background, const Color(0xFF17191D)); // carbon
    expect(d.card, titanium);
    expect(d.onCard.text, indigo);
    expect(d.onCard.brandMoss, plum);
    expect(d.text, titanium);
    expect(d.brandMoss, titanium);
    expect(d.brandDeep, indigo);
    expect(d.onBrand, indigo);
    const l = KentaPalette.light;
    expect(l.brandMoss, plum);
    expect(l.onBrand, titanium);
    expect(l.brandDeep, indigo);
    expect(l.text, indigo);
  });

  for (final entry in {
    'light': KentaPalette.light,
    'dark': KentaPalette.dark,
  }.entries) {
    group('contrast >= 4.5:1 (${entry.key})', () {
      final p = entry.value;
      // What is drawn on cards uses the palette for card content.
      final c = p.onCard;
      final pairs = <String, (Color fg, Color bg)>{
        'text on background': (p.text, p.background),
        'text on card': (c.text, p.card),
        'text on gradient top': (p.text, p.gradient.first),
        'secondary on background': (p.textSecondary, p.background),
        'secondary on card': (c.textSecondary, p.card),
        'secondary on gradient top': (p.textSecondary, p.gradient.first),
        'on-gradient text on gradient top': (
          p.textOnGradient,
          p.gradient.first,
        ),
        'on-gradient text on hero top': (
          p.textOnGradient,
          p.gradientHero.first,
        ),
        'accent on background': (p.accentText, p.background),
        'accent on card': (c.accentText, p.card),
        'accent on gradient top': (p.accentText, p.gradient.first),
        'positive on card': (c.positive, p.card),
        'positive on background': (p.positive, p.background),
        'negative on card': (c.negative, p.card),
        'negative on background': (p.negative, p.background),
        'chip positive': (
          p.chipPositiveText,
          over(p.chipPositiveBackground, p.gradient[1]),
        ),
        'chip positive on background': (
          p.chipPositiveText,
          over(p.chipPositiveBackground, p.background),
        ),
        'chip negative': (p.chipNegativeText, p.chipNegativeBackground),
        'label on primary button': (p.onBrand, p.brandMoss),
        'on-mint on mint': (p.onMint, p.mint),
        'on-mint on mint (on a card)': (c.onMint, c.mint),
        'avatar sage (on a card)': (
          c.avatarSage.foreground,
          c.avatarSage.background,
        ),
        'avatar blue (on a card)': (
          c.avatarBlue.foreground,
          c.avatarBlue.background,
        ),
        'chip positive (on a card)': (
          c.chipPositiveText,
          over(c.chipPositiveBackground, p.card),
        ),
        'chip negative (on a card)': (
          c.chipNegativeText,
          c.chipNegativeBackground,
        ),
        'label on primary button (on a card)': (c.onBrand, c.brandMoss),
        'avatar sage': (p.avatarSage.foreground, p.avatarSage.background),
        'avatar blue': (p.avatarBlue.foreground, p.avatarBlue.background),
        'avatar "me"': (p.onBrand, p.brandMoss),
        'toast text on toast': (p.cream, p.brandDeep),
        'placeholder on card': (c.placeholder, p.card),
        'segment label on track': (p.textOnGradient, p.segmentTrack),
        'selected segment on pill': (p.text, p.segmentPill),
      };
      pairs.forEach((name, pair) {
        test(name, () {
          final ratio = contrast(pair.$1, pair.$2);
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason: '$name = ${ratio.toStringAsFixed(2)}',
          );
        });
      });
    });
  }

  test('the gradient ends in the background colour (it fades out)', () {
    for (final p in [KentaPalette.light, KentaPalette.dark]) {
      expect(p.gradient.last, p.background);
      expect(p.gradientHero.last, p.background);
    }
  });
}
