import 'dart:async';

import 'package:core_l10n/core_l10n.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';

import 'scope.dart';
import 'screens/root_screen.dart';
import 'services/kenta_services.dart';

const bool _galleryFlag = bool.fromEnvironment('KENTA_GALLERY');

/// Root of the app.
///
/// Uses `WidgetsApp` (no Material, no Cupertino): every visual component is
/// our own and lives in `core_ui`. Theme and language come from the settings
/// stored on the phone, and change live when the user changes them.
///
/// [showGallery] shows the component gallery (a development tool) instead of
/// the app. By default only in builds made with
/// `--dart-define=KENTA_GALLERY=true`; release builds without the flag drop
/// the gallery at compile time.
class KentaApp extends StatefulWidget {
  const KentaApp({
    required this.storage,
    required this.services,
    this.showGallery = _galleryFlag,
    this.splashMinimum = const Duration(milliseconds: 650),
    super.key,
  });

  final KentaStorage storage;
  final KentaServices services;
  final bool showGallery;

  /// The least time the logo splash stays up while the app decides what to
  /// show first (tests pass zero).
  final Duration splashMinimum;

  @override
  State<KentaApp> createState() => _KentaAppState();
}

class _KentaAppState extends State<KentaApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Reads the local copy and connects to the store in the background; the
    // app never waits for the store.
    unawaited(widget.services.entitlement.start());
    unawaited(widget.services.trial?.refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Coming back to the app is when a day may have passed.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(widget.services.trial?.refresh());
    }
  }

  late final Stream<String?> _theme = widget.storage.settings.watch(
    SettingsRepository.themeMode,
  );
  late final Stream<String?> _language = widget.storage.settings.watch(
    SettingsRepository.language,
  );

  static KentaThemeMode _modeOf(String? value) => switch (value) {
    'light' => KentaThemeMode.light,
    'dark' => KentaThemeMode.dark,
    'system' => KentaThemeMode.system,
    // Nothing chosen yet: the plum look, which is the brand.
    _ => KentaThemeMode.dark,
  };

  /// The language the user picked, or null to follow the system.
  static Locale? _localeOf(String? value) =>
      value == 'es' || value == 'en' ? Locale(value!) : null;

  /// Spanish and English only; any other system language gets Spanish, the
  /// app's main language.
  static Locale _resolve(Locale? locale, Iterable<Locale> supported) {
    for (final candidate in supported) {
      if (candidate.languageCode == locale?.languageCode) return candidate;
    }
    return const Locale('es');
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<String?>(
      stream: _language,
      builder: (context, language) => StreamBuilder<String?>(
        stream: _theme,
        builder: (context, theme) => KentaScope(
          storage: widget.storage,
          services: widget.services,
          child: WidgetsApp(
            title: 'Kenta',
            color: const Color(0xFF17191D),
            debugShowCheckedModeBanner: false,
            locale: _localeOf(language.data),
            localeResolutionCallback: _resolve,
            localizationsDelegates: KentaStrings.localizationsDelegates,
            supportedLocales: KentaStrings.supportedLocales,
            pageRouteBuilder: <T>(settings, builder) =>
                KentaPageRoute<T>(builder: builder, settings: settings),
            builder: (context, child) => KentaTheme(
              mode: _modeOf(theme.data),
              child: KentaThemeReveal(child: child!),
            ),
            home: kShowComponentGallery && widget.showGallery
                ? const ComponentGalleryScreen()
                : RootScreen(splashMinimum: widget.splashMinimum),
          ),
        ),
      ),
    );
  }
}
