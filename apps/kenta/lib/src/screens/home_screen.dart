import 'package:core_l10n/core_l10n.dart';
import 'package:core_paywall/core_paywall.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';

import '../format.dart';
import '../scope.dart';
import 'backup_reminder.dart';
import 'common.dart';
import 'create_group_screen.dart';
import 'group_screen.dart';
import 'paywall_screen.dart';
import 'settings_screen.dart';

/// 2 · Grupos: the total balance and the list of groups.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final Stream<List<GroupSummary>> _groups = context.storage.groups
      .watchSummaries();

  bool _opening = false;

  Future<void> _newGroup() async {
    // One tap, one screen: the limit check below takes a moment.
    if (_opening) return;
    _opening = true;
    try {
      await _startNewGroup();
    } finally {
      _opening = false;
    }
  }

  Future<void> _startNewGroup() async {
    final counted = await context.storage.groups.countTowardFreeLimit();
    if (!mounted) return;
    // The only moment the limit applies: creating the next group. A group
    // that already exists is never locked.
    if (!FreePlan.canCreateGroup(
      countedGroups: counted,
      isPro: context.entitlement.isPro,
    )) {
      if (!await ensurePro(context, ProFeature.unlimitedGroups)) return;
      if (!mounted) return;
    }
    final id = await Navigator.of(context).push<String>(
      KentaModalRoute<String>(builder: (_) => const CreateGroupScreen()),
    );
    if (id != null && mounted) await _open(id);
  }

  Future<void> _open(String groupId) async {
    final s = KentaStrings.of(context);
    final archived = await Navigator.of(context).push<bool>(
      KentaPageRoute<bool>(builder: (_) => GroupScreen(groupId: groupId)),
    );
    if (archived == true && mounted) {
      KentaToast.show(context, message: s.groupArchivedToast);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = KentaStrings.of(context);
    return StreamBuilder<List<GroupSummary>>(
      stream: _groups,
      builder: (context, snapshot) {
        final all = snapshot.data ?? const <GroupSummary>[];
        final groups = [
          for (final g in all)
            if (!g.isArchived) g,
        ];
        final archived = [
          for (final g in all)
            if (g.isArchived) g,
        ];
        return KentaScaffold(
          animateEntrance: true,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 56,
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: GlassCircleButton(
                    icon: KentaIcon.sliders,
                    semanticLabel: s.menuSettings,
                    onPressed: () => Navigator.of(context).push<void>(
                      KentaPageRoute<void>(
                        builder: (_) => const SettingsScreen(),
                      ),
                    ),
                  ),
                ),
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: LargeTitle(s.groupsTitle),
              ),
              if (groups.isNotEmpty) _Totals(groups: groups),
              const SizedBox(height: 28),
              if (all.isNotEmpty)
                BackupReminder(
                  oldestGroupCreatedAt: all
                      .map((g) => g.group.createdAt)
                      .reduce((a, b) => a.isBefore(b) ? a : b),
                ),
              if (all.isEmpty && snapshot.hasData)
                EmptyState(title: s.homeEmptyTitle, hint: s.homeEmptyHint)
              else ...[
                if (groups.isNotEmpty) ...[
                  SectionHeader(
                    s.yourGroups,
                    trailing: _PlanCounter(used: groups.length),
                  ),
                  InsetList(
                    dividerIndent: 78,
                    children: [
                      for (final g in groups)
                        _GroupRow(summary: g, onTap: () => _open(g.group.id)),
                    ],
                  ),
                ],
                if (archived.isNotEmpty) ...[
                  if (groups.isNotEmpty) const SizedBox(height: 28),
                  SectionHeader(s.archivedHeader),
                  InsetList(
                    dividerIndent: 78,
                    children: [
                      for (final g in archived)
                        _GroupRow(summary: g, onTap: () => _open(g.group.id)),
                    ],
                  ),
                ],
              ],
            ],
          ),
          bottom: PrimaryButton(
            label: s.newGroup,
            icon: KentaIcon.plus,
            onPressed: _newGroup,
          ),
        );
      },
    );
  }
}

/// "1 de 2 gratis" for the free plan, "Pro" once unlocked.
class _PlanCounter extends StatelessWidget {
  const _PlanCounter({required this.used});

  final int used;

  @override
  Widget build(BuildContext context) {
    final s = KentaStrings.of(context);
    final entitlement = context.entitlement;
    return ListenableBuilder(
      listenable: entitlement,
      builder: (context, _) => Text(
        entitlement.isPro
            ? s.proBadge
            : s.freeGroupsCounter(
                used < kFreeGroupLimit ? used : kFreeGroupLimit,
                kFreeGroupLimit,
              ),
        style: context.kenta.text.caption.copyWith(fontSize: 14),
      ),
    );
  }
}

/// "Balance total": the sum of "Tú" in every group, per currency.
class _Totals extends StatelessWidget {
  const _Totals({required this.groups});

  final List<GroupSummary> groups;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final s = KentaStrings.of(context);

    // Money of different currencies is never added together: one total per
    // currency, the most used one is the big number.
    final perCurrency = <String, ({int net, int owed, int owe, int groups})>{};
    for (final g in groups) {
      final code = g.group.baseCurrency;
      final old = perCurrency[code] ?? (net: 0, owed: 0, owe: 0, groups: 0);
      final mine = g.myBalanceMinor;
      perCurrency[code] = (
        net: old.net + mine,
        owed: old.owed + (mine > 0 ? mine : 0),
        owe: old.owe + (mine < 0 ? -mine : 0),
        groups: old.groups + 1,
      );
    }
    final codes = perCurrency.keys.toList()
      ..sort(
        (a, b) => perCurrency[b]!.groups.compareTo(perCurrency[a]!.groups),
      );
    final main = codes.first;
    final total = perCurrency[main]!;
    final currency = currencyOf(main);
    final others = [
      for (final code in codes.skip(1))
        formatMoney(perCurrency[code]!.net, currencyOf(code)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        Text(s.totalBalance, style: theme.text.subtitle.copyWith(fontSize: 17)),
        const SizedBox(height: 4),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AmountText(
            formatMoney(total.net, currency),
            size: AmountSize.hero,
            animate: true,
            delay: const Duration(milliseconds: 120),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (total.owed > 0)
              KentaChip(
                s.chipOwedToYou(formatMoney(total.owed, currency)),
                kind: KentaChipKind.positive,
                animate: true,
                delay: const Duration(milliseconds: 300),
              ),
            if (total.owe > 0)
              KentaChip(
                s.chipYouOwe(formatMoney(total.owe, currency)),
                kind: KentaChipKind.negative,
                animate: true,
                delay: const Duration(milliseconds: 380),
              ),
          ],
        ),
        if (others.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            '${s.otherCurrencies}: ${others.join(' · ')}',
            style: theme.text.subtitle.copyWith(fontSize: 14),
          ),
        ],
      ],
    );
  }
}

class _GroupRow extends StatelessWidget {
  const _GroupRow({required this.summary, required this.onTap});

  final GroupSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final s = KentaStrings.of(context);
    final group = summary.group;
    final currency = currencyOf(group.baseCurrency);
    final mine = summary.myBalanceMinor;
    final subtitle =
        '${s.peopleCount(summary.memberCount)} · '
        '${relativeDays(s, summary.lastActivity)}';
    final amount = formatMoney(mine.abs(), currency);
    final label = mine > 0
        ? s.owedToYouLabel
        : mine < 0
        ? s.youOweLabel
        : s.settledLabel;
    final color = mine > 0
        ? theme.palette.positive
        : mine < 0
        ? theme.palette.negative
        : theme.palette.textSecondary;
    return ListRow(
      leading: GroupAvatar(group),
      title: group.name,
      subtitle: subtitle,
      // The balance never pushes the group name off the row: it takes at most
      // a third of it, the label wraps and the amount shrinks if needed.
      trailing: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: theme.text.small.copyWith(fontSize: 13),
              textAlign: TextAlign.end,
              maxLines: 2,
            ),
            if (mine != 0)
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  amount,
                  style: theme.text.rowTitle.copyWith(
                    fontSize: 17,
                    color: color,
                  ),
                ),
              ),
          ],
        ),
      ),
      showChevron: true,
      dimmed: summary.isArchived,
      onTap: onTap,
      semanticLabel:
          '${group.name}, $subtitle, $label${mine == 0 ? '' : ' $amount'}',
    );
  }
}
