import 'package:core_ui/core_ui.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<TextStyle> all(KentaTextStyles t) => [
    t.largeTitle,
    t.title,
    t.amountHero,
    t.amountPrice,
    t.amountCard,
    t.amountBalance,
    t.navTitle,
    t.body,
    t.lead,
    t.rowTitle,
    t.rowLabel,
    t.caption,
    t.subtitle,
    t.small,
    t.sectionHeader,
    t.chip,
    t.button,
    t.link,
    t.segment,
    t.avatar(15, const Color(0xFF000000)),
  ];

  for (final palette in [KentaPalette.light, KentaPalette.dark]) {
    test('no text style has a shadow (${palette.brightness.name})', () {
      for (final style in all(KentaTextStyles(palette))) {
        expect(style.shadows, isEmpty);
      }
    });
  }

  test('sizes and weights', () {
    final t = KentaTextStyles(KentaPalette.light);
    expect(t.largeTitle.fontSize, 34);
    expect(t.largeTitle.fontWeight, FontWeight.w600);
    expect(t.amountHero.fontSize, 48);
    expect(t.amountPrice.fontSize, 42);
    expect(t.body.fontSize, 17);
    expect(t.rowTitle.fontSize, 16);
    expect(t.rowTitle.fontWeight, FontWeight.w600);
    expect(t.sectionHeader.fontSize, 13);
  });

  test('text uses the bundled Roboto', () {
    final t = KentaTextStyles(KentaPalette.light);
    for (final style in [t.body, t.rowTitle, t.button, t.caption]) {
      expect(style.fontFamily, 'packages/core_ui/Roboto');
    }
  });

  test('titles and big amounts use the bundled Noto Serif', () {
    final t = KentaTextStyles(KentaPalette.light);
    for (final style in [
      t.largeTitle,
      t.title,
      t.amountHero,
      t.amountPrice,
      t.amountCard,
      t.amountBalance,
    ]) {
      expect(style.fontFamily, 'packages/core_ui/NotoSerif');
    }
  });
}
