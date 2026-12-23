import 'package:core_l10n/core_l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../icons/kenta_icon.dart';
import '../icons/kenta_logo.dart';
import '../motion/entrances.dart';
import '../motion/loops.dart';
import '../motion/pressable.dart';
import '../theme/kenta_theme.dart';
import '../tokens/motion.dart';
import '../widgets/avatar.dart';
import '../widgets/bottom_bar.dart';
import '../widgets/buttons.dart';
import '../widgets/cards.dart';
import '../widgets/check_ring.dart';
import '../widgets/chip.dart';
import '../widgets/form_rows.dart';
import '../widgets/nav_bar.dart';
import '../widgets/segmented_control.dart';
import '../widgets/switch.dart';
import '../widgets/text_field.dart';
import '../widgets/text_widgets.dart';
import 'demo_screens.dart';

/// True when the gallery may be shown: debug builds, or any build made with
/// `--dart-define=KENTA_GALLERY=true`. Release builds without the flag drop
/// the gallery (and its dummy data) at compile time. The app only opens it
/// when the flag is given (see decision #64).
const bool kShowComponentGallery =
    kDebugMode || bool.fromEnvironment('KENTA_GALLERY');

enum _Page { components, welcome, groups, detail, balances }

/// Development tool: every component of the design system on one page, plus
/// static copies of the prototype's screens to compare side by side with
/// `docs/diseno/capturas`. It has dummy data and is NOT part of the product.
///
/// Controls: theme (system/light/dark), text size up to 130 %, reduce motion
/// and "replay animations".
class ComponentGalleryScreen extends StatefulWidget {
  const ComponentGalleryScreen({
    this.initialPage = 'components',
    this.initialTheme = 'system',
    this.initialTextScale = 1,
    this.initialReduceMotion = false,
    super.key,
  });

  /// `components`, `welcome`, `groups`, `detail` or `balances`. Lets a script
  /// open straight on a page to take screenshots.
  final String initialPage;

  /// `system`, `light` or `dark`.
  final String initialTheme;
  final double initialTextScale;
  final bool initialReduceMotion;

  @override
  State<ComponentGalleryScreen> createState() => _ComponentGalleryScreenState();
}

class _ComponentGalleryScreenState extends State<ComponentGalleryScreen> {
  late KentaThemeMode _mode = KentaThemeMode.values.firstWhere(
    (m) => m.name == widget.initialTheme,
    orElse: () => KentaThemeMode.system,
  );
  late double _textScale = widget.initialTextScale;
  late bool _reduceMotion = widget.initialReduceMotion;
  int _replay = 0;
  late _Page _page = _Page.values.firstWhere(
    (p) => p.name == widget.initialPage,
    orElse: () => _Page.components,
  );

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final scaled = media.copyWith(
      textScaler: TextScaler.linear(_textScale),
      disableAnimations: _reduceMotion || media.disableAnimations,
    );
    return KentaTheme(
      mode: _mode,
      child: Builder(
        builder: (context) {
          final palette = context.kenta.palette;
          return ColoredBox(
            color: palette.background,
            child: Column(
              children: [
                _Controls(
                  mode: _mode,
                  textScale: _textScale,
                  reduceMotion: _reduceMotion,
                  page: _page,
                  onMode: (v) => setState(() => _mode = v),
                  onTextScale: (v) => setState(() => _textScale = v),
                  onReduceMotion: (v) => setState(() => _reduceMotion = v),
                  onPage: (v) => setState(() => _page = v),
                  onReplay: () => setState(() => _replay++),
                ),
                Expanded(
                  child: MediaQuery(
                    data: scaled,
                    // A new key restarts every entrance animation.
                    child: KeyedSubtree(
                      key: ValueKey((_page, _replay, _reduceMotion, _mode)),
                      child: switch (_page) {
                        _Page.components => const _Components(),
                        _Page.welcome => const DemoWelcome(),
                        _Page.groups => const DemoGroups(),
                        _Page.detail => const DemoGroupDetail(),
                        _Page.balances => const DemoBalances(),
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.mode,
    required this.textScale,
    required this.reduceMotion,
    required this.page,
    required this.onMode,
    required this.onTextScale,
    required this.onReduceMotion,
    required this.onPage,
    required this.onReplay,
  });

  final KentaThemeMode mode;
  final double textScale;
  final bool reduceMotion;
  final _Page page;
  final ValueChanged<KentaThemeMode> onMode;
  final ValueChanged<double> onTextScale;
  final ValueChanged<bool> onReduceMotion;
  final ValueChanged<_Page> onPage;
  final VoidCallback onReplay;

  static const _pageNames = {
    _Page.components: 'Componentes',
    _Page.welcome: 'Bienvenida',
    _Page.groups: 'Grupos',
    _Page.detail: 'Gastos',
    _Page.balances: 'Saldos',
  };

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final small = theme.text.small;
    Widget chip(String label, bool on, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Pressable(
        onTap: onTap,
        selected: on,
        semanticLabel: label,
        child: Center(
          widthFactor: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: on ? theme.palette.brandMoss : theme.palette.mint,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text(
                label,
                style: small.copyWith(
                  color: on ? theme.palette.onBrand : theme.palette.onMint,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: ColoredBox(
        color: theme.palette.card,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final p in _Page.values)
                    chip(_pageNames[p]!, p == page, () => onPage(p)),
                  const SizedBox(width: 10),
                  chip(
                    'Auto',
                    mode == KentaThemeMode.system,
                    () => onMode(KentaThemeMode.system),
                  ),
                  chip(
                    'Claro',
                    mode == KentaThemeMode.light,
                    () => onMode(KentaThemeMode.light),
                  ),
                  chip(
                    'Oscuro',
                    mode == KentaThemeMode.dark,
                    () => onMode(KentaThemeMode.dark),
                  ),
                  const SizedBox(width: 10),
                  for (final s in const [1.0, 1.15, 1.3])
                    chip(
                      '${(s * 100).round()}%',
                      textScale == s,
                      () => onTextScale(s),
                    ),
                  const SizedBox(width: 10),
                  chip(
                    'Reducir mov.',
                    reduceMotion,
                    () => onReduceMotion(!reduceMotion),
                  ),
                  chip('Repetir', false, onReplay),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Every component, one section each.
class _Components extends StatefulWidget {
  const _Components();

  @override
  State<_Components> createState() => _ComponentsState();
}

class _ComponentsState extends State<_Components> {
  int _segment = 0;
  bool _checkA = false;
  bool _checkB = true;
  bool _dimmed = false;
  bool _switch = true;
  final _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final s = KentaStrings.of(context);
    Widget section(String name, Widget child) => Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name.toUpperCase(), style: theme.text.sectionHeader),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
    return ColoredBox(
      color: theme.palette.background,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              section(
                'Logo (flota) y colores',
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Floating(child: KentaLogo(size: 72)),
                    const SizedBox(width: 8),
                    for (final c in [
                      theme.palette.brandDeep,
                      theme.palette.brandMoss,
                      theme.palette.cream,
                      theme.palette.mint,
                      theme.palette.positive,
                      theme.palette.negative,
                    ])
                      SizedBox.square(
                        dimension: 28,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(color: theme.palette.cardBorder),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              section(
                'Tipografía (sin sombra)',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const LargeTitle('Viaje a Montañita'),
                    const SizedBox(height: 8),
                    const AmountText(
                      '−\$13.75',
                      size: AmountSize.hero,
                      animate: true,
                    ),
                    Text(s.totalBalance, style: theme.text.subtitle),
                    const SizedBox(height: 8),
                    Text(s.welcomeLead, style: theme.text.lead),
                    Text(s.tapToMark, style: theme.text.caption),
                  ],
                ),
              ),
              section(
                'Botones',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PrimaryButton(
                      label: s.newGroup,
                      icon: KentaIcon.plus,
                      onPressed: () {},
                    ),
                    const SizedBox(height: 12),
                    PrimaryButton(
                      label: s.createFirstGroup,
                      hero: true,
                      onPressed: () {},
                    ),
                    const SizedBox(height: 12),
                    PrimaryButton(label: s.saveExpense, onPressed: null),
                    const SizedBox(height: 12),
                    SecondaryButton(
                      label: s.shareSummary,
                      icon: KentaIcon.share,
                      onPressed: () {},
                    ),
                    const SizedBox(height: 4),
                    Center(
                      child: TextLinkButton(
                        label: s.restorePurchase,
                        onPressed: () {},
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        GlassCircleButton(
                          icon: KentaIcon.close,
                          semanticLabel: s.close,
                          onPressed: () {},
                        ),
                        const SizedBox(width: 12),
                        GlassCircleButton(
                          icon: KentaIcon.share,
                          semanticLabel: s.shareSummary,
                          onPressed: () {},
                        ),
                        const SizedBox(width: 12),
                        BackLink(label: s.groupsTitle, onPressed: () {}),
                      ],
                    ),
                  ],
                ),
              ),
              section(
                'Barra inferior',
                KentaBottomBar(
                  items: [
                    KentaBarItem(
                      icon: KentaIcon.back,
                      label: s.groupsTitle,
                      onTap: () {},
                    ),
                    KentaBarItem(
                      icon: KentaIcon.receipt,
                      label: s.tabExpenses,
                      selected: _segment == 0,
                      onTap: () => setState(() => _segment = 0),
                    ),
                    KentaBarItem(
                      icon: KentaIcon.plus,
                      label: s.addExpense,
                      prominent: true,
                      onTap: () {},
                    ),
                    KentaBarItem(
                      icon: KentaIcon.balance,
                      label: s.tabBalances,
                      selected: _segment == 1,
                      onTap: () => setState(() => _segment = 1),
                    ),
                    KentaBarItem(
                      icon: KentaIcon.people,
                      label: s.people,
                      onTap: () {},
                    ),
                  ],
                ),
              ),
              section(
                'Selector y chips',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SegmentedControl(
                      labels: [s.tabExpenses, s.tabBalances],
                      selectedIndex: _segment,
                      onChanged: (v) => setState(() => _segment = v),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        KentaChip(
                          s.chipOwedToYou(r'$5.00'),
                          kind: KentaChipKind.positive,
                          animate: true,
                        ),
                        KentaChip(
                          s.chipYouOwe(r'$18.75'),
                          kind: KentaChipKind.negative,
                          animate: true,
                        ),
                        KentaChip(s.balanceSettled, animate: true),
                      ],
                    ),
                  ],
                ),
              ),
              section(
                'Iconos',
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    for (final icon in KentaIcon.values)
                      KentaIconView(
                        icon,
                        color: context.kenta.palette.text,
                        size: 26,
                      ),
                  ],
                ),
              ),
              section(
                'Avatares',
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    const Avatar(initial: 'T', tone: AvatarTone.me),
                    const Avatar(initial: 'A', tone: AvatarTone.sage),
                    const Avatar(initial: 'L'),
                    const Avatar(initial: 'C', tone: AvatarTone.blue),
                    const Avatar(
                      initial: 'M',
                      tone: AvatarTone.me,
                      size: 48,
                      square: true,
                    ),
                    const Avatar(initial: 'D', size: 48, square: true),
                    const Avatar(initial: 'x', size: 36),
                  ],
                ),
              ),
              section(
                'Tarjeta y filas',
                Column(
                  children: [
                    InsetCard(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.groupTotal, style: theme.text.caption),
                                const AmountText(
                                  r'$252.00',
                                  size: AmountSize.card,
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.yourBalance, style: theme.text.caption),
                                AmountText(
                                  r'+$5.00',
                                  color: theme.palette.positive,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    InsetList(
                      children: [
                        ListRow(
                          leading: const Avatar(
                            initial: 'A',
                            tone: AvatarTone.sage,
                          ),
                          title: 'Hospedaje',
                          subtitle: '${s.paidByName('Ana')} · 19 dic',
                          trailing: Text(
                            r'$120.00',
                            style: theme.text.rowTitle,
                          ),
                        ),
                        ListRow(
                          leading: const Avatar(
                            initial: 'C',
                            tone: AvatarTone.blue,
                          ),
                          title: s.namePaysName('Carla', 'Ana'),
                          subtitle: _dimmed ? s.statusDone : s.statusPending,
                          dimmed: _dimmed,
                          onTap: () => setState(() => _dimmed = !_dimmed),
                          semanticLabel: s.namePaysName('Carla', 'Ana'),
                          trailing: Text(r'$39.00', style: theme.text.rowTitle),
                        ),
                        ListRow(
                          leading: const Avatar(
                            initial: 'M',
                            tone: AvatarTone.me,
                            size: 48,
                            square: true,
                          ),
                          title: 'Viaje a Montañita',
                          subtitle: '${s.peopleCount(4)} · ${s.daysAgo(2)}',
                          showChevron: true,
                          onTap: () {},
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              section(
                'Círculos de pago',
                Row(
                  children: [
                    CheckRing(
                      checked: _checkA,
                      onChanged: (v) => setState(() => _checkA = v),
                      semanticLabel: s.namePaysName('Carla', 'Ana'),
                    ),
                    const SizedBox(width: 12),
                    CheckRing(
                      checked: _checkB,
                      onChanged: (v) => setState(() => _checkB = v),
                      semanticLabel: s.namePaysName('Luis', 'Ana'),
                    ),
                    const SizedBox(width: 12),
                    const CheckRing(
                      checked: false,
                      onChanged: null,
                      semanticLabel: '—',
                    ),
                  ],
                ),
              ),
              section(
                'Formularios',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    InputCard(
                      label: s.concept,
                      child: KentaTextField(
                        controller: _field,
                        semanticLabel: s.descriptionFieldLabel,
                        hint: s.conceptHint,
                        textAlign: TextAlign.end,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: SelectCard(
                            label: s.paidByLabel,
                            value: s.you,
                            onTap: () {},
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: SelectCard(
                            label: s.date,
                            value: s.today,
                            onTap: () {},
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    InsetCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              s.multiplePayers,
                              style: theme.text.body,
                            ),
                          ),
                          KentaSwitch(
                            value: _switch,
                            onChanged: (v) => setState(() => _switch = v),
                            semanticLabel: s.multiplePayers,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 24,
                      children: [
                        NavAction(label: s.cancel, onPressed: () {}),
                        NavAction(label: s.done, onPressed: () {}, bold: true),
                      ],
                    ),
                  ],
                ),
              ),
              section(
                'Animaciones de entrada',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      KentaMotion.reduced(context)
                          ? 'Reducir movimiento: ACTIVO (estado final al instante)'
                          : 'Reducir movimiento: apagado',
                      style: theme.text.caption,
                    ),
                    const SizedBox(height: 10),
                    for (var i = 0; i < 3; i++)
                      RiseIn.staggered(
                        index: i,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: InsetCard(
                            padding: const EdgeInsets.all(14),
                            child: Text(
                              'RiseIn · elemento ${i + 1}',
                              style: theme.text.rowLabel,
                            ),
                          ),
                        ),
                      ),
                    const PopIn(
                      child: KentaChip('PopIn', kind: KentaChipKind.positive),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
