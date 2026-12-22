import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';

import 'create_group_screen.dart';

/// 1 · Bienvenida. Shown only the first time.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({required this.onGroupCreated, super.key});

  /// Called with the id of the group the user just created.
  final ValueChanged<String> onGroupCreated;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final s = KentaStrings.of(context);
    return KentaScaffold(
      backdrop: KentaBackdropStyle.hero,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 64),
          const Center(child: Floating(child: KentaLogo())),
          const SizedBox(height: 20),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: LargeTitle(
                s.welcomeTitle,
                textAlign: TextAlign.center,
                delay: const Duration(milliseconds: 100),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: RiseIn(
                delay: const Duration(milliseconds: 250),
                child: Text(
                  s.welcomeLead,
                  textAlign: TextAlign.center,
                  style: theme.text.lead.copyWith(
                    color: theme.palette.isDark
                        ? theme.palette.textOnGradient
                        : const Color(0xFF2C2C2E),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 44),
          RiseIn(
            delay: const Duration(milliseconds: 400),
            child: FeatureList(
              items: [
                (icon: KentaIcon.wifiOff, text: s.featureOffline),
                (icon: KentaIcon.people, text: s.featureNoAccount),
                (icon: KentaIcon.coin, text: s.featureOneTime),
              ],
            ),
          ),
        ],
      ),
      bottom: PrimaryButton(
        label: s.createFirstGroup,
        hero: true,
        onPressed: () async {
          final id = await Navigator.of(context).push<String>(
            KentaModalRoute<String>(builder: (_) => const CreateGroupScreen()),
          );
          if (id != null) onGroupCreated(id);
        },
      ),
    );
  }
}
