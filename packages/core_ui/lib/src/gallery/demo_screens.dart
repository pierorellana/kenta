import 'package:core_l10n/core_l10n.dart';
import 'package:flutter/widgets.dart';

import '../icons/kenta_icon.dart';
import '../icons/kenta_logo.dart';
import '../motion/entrances.dart';
import '../motion/loops.dart';
import '../theme/kenta_theme.dart';
import '../widgets/avatar.dart';
import '../widgets/backdrop.dart';
import '../widgets/buttons.dart';
import '../widgets/cards.dart';
import '../widgets/check_ring.dart';
import '../widgets/chip.dart';
import '../widgets/nav_bar.dart';
import '../widgets/scaffold.dart';
import '../widgets/segmented_control.dart';
import '../widgets/text_widgets.dart';

// Static copies of the prototype's screens, built only from the design
// system's components. DUMMY DATA, for visual comparison only: the real
// screens are built in Hito 4 on top of the same components.

/// 1 · Bienvenida.
class DemoWelcome extends StatelessWidget {
  const DemoWelcome({super.key});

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
          Column(
            children: [
              const Floating(child: KentaLogo()),
              const SizedBox(height: 20),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Center(
                  child: LargeTitle(
                    s.welcomeTitle,
                    textAlign: TextAlign.center,
                    delay: const Duration(milliseconds: 100),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              ConstrainedBox(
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
            ],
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
        onPressed: () {},
      ),
    );
  }
}

/// 2 · Grupos.
class DemoGroups extends StatelessWidget {
  const DemoGroups({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final s = KentaStrings.of(context);
    return KentaScaffold(
      animateEntrance: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 56),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LargeTitle(s.groupsTitle),
          ),
          const SizedBox(height: 14),
          Text(
            s.totalBalance,
            style: theme.text.subtitle.copyWith(fontSize: 17),
          ),
          const SizedBox(height: 4),
          const Align(
            alignment: AlignmentDirectional.centerStart,
            child: AmountText(
              '−\$13.75',
              size: AmountSize.hero,
              animate: true,
              delay: Duration(milliseconds: 120),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              KentaChip(
                s.chipOwedToYou(r'$5.00'),
                kind: KentaChipKind.positive,
                animate: true,
                delay: const Duration(milliseconds: 300),
              ),
              KentaChip(
                s.chipYouOwe(r'$18.75'),
                kind: KentaChipKind.negative,
                animate: true,
                delay: const Duration(milliseconds: 380),
              ),
            ],
          ),
          const SizedBox(height: 28),
          SectionHeader(
            s.yourGroups,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                KentaIconView(
                  KentaIcon.lock,
                  color: theme.palette.accentText,
                  size: 14,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    s.groupsUsage(2, 2),
                    style: theme.text.link.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          InsetList(
            dividerIndent: 78,
            children: [
              ListRow(
                leading: const Avatar(
                  initial: 'M',
                  tone: AvatarTone.me,
                  size: 48,
                  square: true,
                ),
                title: 'Viaje a Montañita',
                subtitle: '${s.peopleCount(4)} · ${s.daysAgo(2)}',
                trailing: _Owed(
                  label: s.owedToYouLabel,
                  amount: r'$5.00',
                  positive: true,
                ),
                showChevron: true,
                onTap: () {},
              ),
              ListRow(
                leading: const Avatar(initial: 'D', size: 48, square: true),
                title: 'Departamento',
                subtitle: '${s.peopleCount(3)} · ${s.yesterday}',
                trailing: _Owed(
                  label: s.youOweLabel,
                  amount: r'$18.75',
                  positive: false,
                ),
                showChevron: true,
                onTap: () {},
              ),
            ],
          ),
        ],
      ),
      bottom: PrimaryButton(
        label: s.newGroup,
        icon: KentaIcon.plus,
        onPressed: () {},
      ),
    );
  }
}

class _Owed extends StatelessWidget {
  const _Owed({
    required this.label,
    required this.amount,
    required this.positive,
  });

  final String label;
  final String amount;
  final bool positive;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: theme.text.small.copyWith(fontSize: 13)),
        Text(
          amount,
          style: theme.text.rowTitle.copyWith(
            fontSize: 17,
            color: positive ? theme.palette.positive : theme.palette.negative,
          ),
        ),
      ],
    );
  }
}

/// Group header shared by the detail and the balances screens.
class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.tab, required this.onTab});

  final int tab;
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final s = KentaStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KentaNavBar(
          leading: BackLink(label: s.groupsTitle, onPressed: () {}),
        ),
        const SizedBox(height: 4),
        const Align(
          alignment: AlignmentDirectional.centerStart,
          child: LargeTitle('Viaje a Montañita'),
        ),
        const SizedBox(height: 4),
        Text(
          'Tú, Ana, Luis y Carla · USD',
          style: theme.text.subtitle.copyWith(fontSize: 17),
        ),
        const SizedBox(height: 16),
        SegmentedControl(
          labels: [s.tabExpenses, s.tabBalances],
          selectedIndex: tab,
          onChanged: onTab,
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

/// 3 · Gastos del grupo.
class DemoGroupDetail extends StatefulWidget {
  const DemoGroupDetail({super.key});

  @override
  State<DemoGroupDetail> createState() => _DemoGroupDetailState();
}

class _DemoGroupDetailState extends State<DemoGroupDetail> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    if (_tab == 1) return DemoBalances(onTab: (v) => setState(() => _tab = v));
    final theme = context.kenta;
    final s = KentaStrings.of(context);
    Widget stat(String label, Widget value) => Expanded(
      child: InsetCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.text.caption.copyWith(fontSize: 14)),
            value,
          ],
        ),
      ),
    );
    return KentaScaffold(
      animateEntrance: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _GroupHeader(tab: _tab, onTab: (v) => setState(() => _tab = v)),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              stat(s.groupTotal, const AmountText(r'$252.00')),
              const SizedBox(width: 14),
              stat(
                s.yourBalance,
                AmountText(r'+$5.00', color: theme.palette.positive),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SectionHeader(
            s.expensesHeader,
            trailing: Text(
              s.expenseCount(4),
              style: theme.text.caption.copyWith(fontSize: 14),
            ),
          ),
          InsetList(
            children: [
              _expense(
                theme,
                'A',
                AvatarTone.sage,
                'Hospedaje',
                '${s.paidByName('Ana')} · 19 dic',
                r'$120.00',
              ),
              _expense(
                theme,
                'T',
                AvatarTone.me,
                'Cena en Olón',
                '${s.paidByYou} · 19 dic',
                r'$68.00',
              ),
              _expense(
                theme,
                'L',
                AvatarTone.mint,
                'Gasolina',
                '${s.paidByName('Luis')} · 18 dic',
                r'$40.00',
              ),
              _expense(
                theme,
                'C',
                AvatarTone.blue,
                'Cervezas',
                '${s.paidByName('Carla')} · 18 dic',
                r'$24.00',
              ),
            ],
          ),
        ],
      ),
      bottom: PrimaryButton(
        label: s.addExpense,
        icon: KentaIcon.plus,
        onPressed: () {},
      ),
    );
  }

  Widget _expense(
    KentaThemeData theme,
    String initial,
    AvatarTone tone,
    String title,
    String subtitle,
    String amount,
  ) => ListRow(
    leading: Avatar(initial: initial, tone: tone),
    title: title,
    subtitle: subtitle,
    trailing: Text(amount, style: theme.text.rowTitle.copyWith(fontSize: 17)),
    onTap: () {},
    semanticLabel: '$title, $subtitle, $amount',
  );
}

/// 4 · Saldos.
class DemoBalances extends StatefulWidget {
  const DemoBalances({this.onTab, super.key});

  /// Called when the user picks the other tab, so the host can switch screens.
  final ValueChanged<int>? onTab;

  @override
  State<DemoBalances> createState() => _DemoBalancesState();
}

class _DemoBalancesState extends State<DemoBalances> {
  final _done = <int>{};

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final s = KentaStrings.of(context);
    final payments = [
      ('C', AvatarTone.blue, s.namePaysName('Carla', 'Ana'), r'$39.00'),
      ('L', AvatarTone.mint, s.namePaysName('Luis', 'Ana'), r'$18.00'),
      ('L', AvatarTone.mint, s.namePaysYou('Luis'), r'$5.00'),
    ];
    return KentaScaffold(
      animateEntrance: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _GroupHeader(tab: 1, onTab: (v) => widget.onTab?.call(v)),
          InsetCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.yourBalance,
                  style: theme.text.caption.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 4),
                AmountText(
                  s.balanceOwedToYou(r'$5.00'),
                  size: AmountSize.balance,
                  animate: true,
                ),
                const SizedBox(height: 4),
                Text(
                  s.nameOwesYou('Luis', r'$5.00'),
                  style: theme.text.caption.copyWith(fontSize: 16),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          SectionHeader(
            s.settleHeader,
            trailing: Text(
              s.paymentsRemaining(payments.length - _done.length),
              style: theme.text.caption.copyWith(fontSize: 14),
            ),
          ),
          InsetList(
            children: [
              for (var i = 0; i < payments.length; i++)
                ListRow(
                  leading: Avatar(
                    initial: payments[i].$1,
                    tone: payments[i].$2,
                  ),
                  title: payments[i].$3,
                  subtitle: _done.contains(i) ? s.statusDone : s.statusPending,
                  dimmed: _done.contains(i),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        payments[i].$4,
                        style: theme.text.rowTitle.copyWith(fontSize: 17),
                      ),
                      const SizedBox(width: 4),
                      CheckRing(
                        checked: _done.contains(i),
                        semanticLabel: '${payments[i].$3}, ${payments[i].$4}',
                        onChanged: (v) =>
                            setState(() => v ? _done.add(i) : _done.remove(i)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
            child: Text(
              s.tapToMark,
              style: theme.text.caption.copyWith(fontSize: 15),
            ),
          ),
        ],
      ),
      bottom: PrimaryButton(
        label: s.shareSummary,
        icon: KentaIcon.share,
        onPressed: () {},
      ),
    );
  }
}
