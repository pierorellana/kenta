import 'package:core_l10n/core_l10n.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';

import '../scope.dart';
import 'group_screen.dart';
import 'home_screen.dart';
import 'welcome_screen.dart';

/// First screen: Welcome the very first time (nothing saved yet), Home
/// afterwards. The choice is made once, when the app starts, behind a short
/// splash with the logo (no splash at all with "reduce motion").
class RootScreen extends StatefulWidget {
  const RootScreen({
    this.splashMinimum = const Duration(milliseconds: 650),
    super.key,
  });

  final Duration splashMinimum;

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  bool? _showWelcome;
  final _splashClock = Stopwatch()..start();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _decide());
  }

  Future<void> _decide() async {
    final storage = context.storage;
    final seen =
        await storage.settings.get(SettingsRepository.welcomeSeen) == 'true';
    final groups = await storage.groups.listSummaries();
    if (!mounted) return;
    // Let the logo be seen for a moment, unless the person asked for less
    // motion.
    if (!KentaMotion.reduced(context) && widget.splashMinimum > Duration.zero) {
      final left = widget.splashMinimum - _splashClock.elapsed;
      if (left > Duration.zero) await Future<void>.delayed(left);
      if (!mounted) return;
    }
    setState(() => _showWelcome = !seen && groups.isEmpty);
  }

  /// The first group was created: from now on Welcome never shows again.
  Future<void> _firstGroupCreated(String groupId) async {
    final storage = context.storage;
    final navigator = Navigator.of(context);
    navigator.push(
      KentaPageRoute<void>(builder: (_) => GroupScreen(groupId: groupId)),
    );
    await storage.settings.set(SettingsRepository.welcomeSeen, 'true');
    if (mounted) setState(() => _showWelcome = false);
  }

  @override
  Widget build(BuildContext context) {
    final show = _showWelcome;
    if (show == null) {
      return const _Splash();
    }
    return show
        ? WelcomeScreen(onGroupCreated: _firstGroupCreated)
        : const HomeScreen();
  }
}

/// The logo on the app's background while the first screen is chosen. It has
/// no text: the name is in the logo and the launch screen matches it.
class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    final s = KentaStrings.of(context);
    return ColoredBox(
      color: context.kenta.palette.background,
      child: Center(
        child: PopIn(child: KentaLogo(size: 112, semanticLabel: s.appName)),
      ),
    );
  }
}
