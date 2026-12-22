import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pumps [child] inside a minimal app with Kenta's theme and localizations.
Future<void> pumpKenta(
  WidgetTester tester,
  Widget child, {
  KentaThemeMode mode = KentaThemeMode.light,
  double textScale = 1,
  bool disableAnimations = false,
  Size size = const Size(390, 844),
  Locale locale = const Locale('es'),
}) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    WidgetsApp(
      color: const Color(0xFFFFFFFF),
      locale: locale,
      localizationsDelegates: KentaStrings.localizationsDelegates,
      supportedLocales: KentaStrings.supportedLocales,
      pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (c, _, _) => builder(c),
      ),
      // The theme and text settings sit above the Navigator, like in the
      // real app, so pushed routes and sheets get them too.
      builder: (context, navigator) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: disableAnimations,
        ),
        child: KentaTheme(mode: mode, child: navigator!),
      ),
      home: child,
    ),
  );
}
