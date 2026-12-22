import 'package:core_ui/core_ui.dart';
import 'package:flutter/foundation.dart';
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

  test('prototype sizes and weights', () {
    final t = KentaTextStyles(KentaPalette.light);
    expect(t.largeTitle.fontSize, 34);
    expect(t.largeTitle.fontWeight, FontWeight.w700);
    expect(t.amountHero.fontSize, 52);
    expect(t.amountPrice.fontSize, 44);
    expect(t.body.fontSize, 17);
    expect(t.rowTitle.fontSize, 16);
    expect(t.rowTitle.fontWeight, FontWeight.w600);
    expect(t.sectionHeader.fontSize, 13);
  });

  test('Android and others use the bundled Inter', () {
    final t = KentaTextStyles(
      KentaPalette.light,
      platform: TargetPlatform.android,
    );
    expect(t.body.fontFamily, 'packages/core_ui/Inter');
  });

  test('iOS uses the system font (SF Pro)', () {
    final t = KentaTextStyles(KentaPalette.light, platform: TargetPlatform.iOS);
    expect(t.body.fontFamily, isNull);
  });
}
