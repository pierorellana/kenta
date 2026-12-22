import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';

import '../scope.dart';
import 'group_screen.dart';
import 'home_screen.dart';
import 'welcome_screen.dart';

/// First screen: Welcome the very first time (nothing saved yet), Home
/// afterwards. The choice is made once, when the app starts.
class RootScreen extends StatefulWidget {
  const RootScreen({super.key});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  bool? _showWelcome;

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
      return ColoredBox(color: context.kenta.palette.background);
    }
    return show
        ? WelcomeScreen(onGroupCreated: _firstGroupCreated)
        : const HomeScreen();
  }
}
