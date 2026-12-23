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
}

/// Gives every Kenta widget below it the colours and text styles of the
/// chosen [mode]. Place it once, above the screens.
class KentaTheme extends StatefulWidget {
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

  /// How long the colours take to cross-fade when the theme changes.
  static const Duration fade = Duration(milliseconds: 350);

  @override
  State<KentaTheme> createState() => _KentaThemeState();
}

/// Holds the palette on screen. When the target palette changes (the user
/// picks another theme, or the system flips) the colours cross-fade from the
/// old palette to the new one instead of jumping. The first build and
/// "reduce motion" never animate.
class _KentaThemeState extends State<KentaTheme>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: KentaTheme.fade,
  );

  KentaPalette? _from;
  KentaPalette? _to;

  KentaPalette get _current {
    final to = _to!;
    final from = _from;
    if (from == null || !_controller.isAnimating) return to;
    return KentaPalette.lerp(
      from,
      to,
      Curves.easeInOut.transform(_controller.value),
    );
  }

  /// Points the palette at what the mode and the system now ask for.
  void _retarget() {
    final platform =
        MediaQuery.maybePlatformBrightnessOf(context) ?? Brightness.light;
    final target = KentaTheme.resolve(widget.mode, platform);
    if (_to == null) {
      _to = target;
      return;
    }
    if (identical(_to, target)) return;
    _from = _current;
    _to = target;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.stop();
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _retarget();
  }

  @override
  void didUpdateWidget(KentaTheme oldWidget) {
    super.didUpdateWidget(oldWidget);
    _retarget();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final data = KentaThemeData(_current);
        return _KentaThemeScope(
          data: data,
          child: DefaultTextStyle(style: data.text.body, child: widget.child),
        );
      },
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
