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
  test('light palette is exactly the prototype', () {
    const p = KentaPalette.light;
    expect(p.brandDeep, const Color(0xFF283B32));
    expect(p.brandMoss, const Color(0xFF40584A));
    expect(p.cream, const Color(0xFFECE6DC));
    expect(p.mint, const Color(0xFFE3EEE6));
    expect(p.cardBorder, const Color(0xFFE4EBE5));
    expect(p.positive, const Color(0xFF2A6F47));
    expect(p.negative, const Color(0xFFB3402F));
    expect(p.text, const Color(0xFF1C1C1E));
    expect(p.textSecondary, const Color(0xFF636366));
    expect(p.gradient, const [
      Color(0xFFD9EBDC),
      Color(0xFFE8F3E8),
      Color(0xFFFFFFFF),
    ]);
    expect(p.gradientHero, const [
      Color(0xFFD4E8D8),
      Color(0xFFE8F3E8),
      Color(0xFFFFFFFF),
    ]);
  });

  for (final entry in {
    'light': KentaPalette.light,
    'dark': KentaPalette.dark,
  }.entries) {
    group('contrast >= 4.5:1 (${entry.key})', () {
      final p = entry.value;
      final pairs = <String, (Color fg, Color bg)>{
        'text on background': (p.text, p.background),
        'text on card': (p.text, p.card),
        'text on gradient top': (p.text, p.gradient.first),
        'secondary on background': (p.textSecondary, p.background),
        'secondary on card': (p.textSecondary, p.card),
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
        'accent on card': (p.accentText, p.card),
        'accent on gradient top': (p.accentText, p.gradient.first),
        'positive on card': (p.positive, p.card),
        'positive on background': (p.positive, p.background),
        'negative on card': (p.negative, p.card),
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
        'white on primary button': (const Color(0xFFFFFFFF), p.brandMoss),
        'on-mint on mint': (p.onMint, p.mint),
        'avatar sage': (p.avatarSage.foreground, p.avatarSage.background),
        'avatar blue': (p.avatarBlue.foreground, p.avatarBlue.background),
        'cream on moss (avatar "me")': (p.cream, p.brandMoss),
        'placeholder on card': (p.placeholder, p.card),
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
