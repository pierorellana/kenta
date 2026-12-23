import 'package:flutter/widgets.dart';

import '../tokens/palette.dart';
import '../tokens/typography.dart';

/// Which palette the app shows.
enum KentaThemeMode {
  /// Follow the system setting.
  system,
  light,
  dark,
}

/// Palette and text styles for the widgets below a [KentaTheme].
@immutable
class KentaThemeData {
  KentaThemeData(this.palette) : text = KentaTextStyles(palette);

  final KentaPalette palette;
  final KentaTextStyles text;

  bool get isDark => palette.isDark;

  /// The theme for what is drawn on a card (see [KentaCardTheme]): the same
  /// theme on the light mode, dark-on-titanium on the dark one. Use it for the
  /// texts and colours you pass to widgets that go inside cards.
  KentaThemeData get onCard => isDark ? KentaThemeData(palette.onCard) : this;
}

/// Gives every Kenta widget below it the colours and text styles of the
/// chosen [mode]. Place it once, above the screens.
class KentaTheme extends StatelessWidget {
  const KentaTheme({
    required this.child,
    this.mode = KentaThemeMode.system,
    super.key,
  });

  final KentaThemeMode mode;
  final Widget child;

  /// The current theme. Throws if there is no [KentaTheme] above.
  static KentaThemeData of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_KentaThemeScope>();
    assert(scope != null, 'No KentaTheme found in the widget tree.');
    return scope!.data;
  }

  static KentaThemeData? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_KentaThemeScope>()?.data;

  /// The palette that corresponds to [mode] and the platform brightness.
  static KentaPalette resolve(KentaThemeMode mode, Brightness platform) {
    switch (mode) {
      case KentaThemeMode.light:
        return KentaPalette.light;
      case KentaThemeMode.dark:
        return KentaPalette.dark;
      case KentaThemeMode.system:
        return platform == Brightness.dark
            ? KentaPalette.dark
            : KentaPalette.light;
    }
  }

  @override
  Widget build(BuildContext context) {
    final platformBrightness =
        MediaQuery.maybePlatformBrightnessOf(context) ?? Brightness.light;
    final data = KentaThemeData(resolve(mode, platformBrightness));
    return _KentaThemeScope(
      data: data,
      child: DefaultTextStyle(style: data.text.body, child: child),
    );
  }
}

/// Re-themes [child] for a surface that is drawn with `palette.card`: in the
/// dark theme the cards are titanium, so what is on them (text, icons, rings)
/// uses the dark-on-titanium palette. In the light theme it changes nothing.
class KentaCardTheme extends StatelessWidget {
  const KentaCardTheme({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = KentaTheme.of(context).palette;
    if (!palette.isDark) return child;
    final data = KentaThemeData(palette.onCard);
    return _KentaThemeScope(
      data: data,
      child: DefaultTextStyle(style: data.text.body, child: child),
    );
  }
}

class _KentaThemeScope extends InheritedWidget {
  const _KentaThemeScope({required this.data, required super.child});

  final KentaThemeData data;

  @override
  bool updateShouldNotify(_KentaThemeScope oldWidget) =>
      oldWidget.data.palette != data.palette;
}

/// Shortcut: `context.kenta`.
extension KentaThemeContext on BuildContext {
  KentaThemeData get kenta => KentaTheme.of(this);
}
