import 'package:core_l10n/core_l10n.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';

import '../format.dart';

/// Avatar of a group member.
class MemberAvatar extends StatelessWidget {
  const MemberAvatar(this.member, {this.size = 40, super.key});

  final MemberRow member;
  final double size;

  @override
  Widget build(BuildContext context) =>
      Avatar(initial: member.name, tone: toneFor(member), size: size);
}

/// Avatar of a group: a rounded square with its first letter.
class GroupAvatar extends StatelessWidget {
  const GroupAvatar(this.group, {super.key});

  final GroupRow group;

  @override
  Widget build(BuildContext context) => Avatar(
    initial: group.name,
    tone: group.name.hashCode.isEven ? AvatarTone.me : AvatarTone.mint,
    size: 48,
    square: true,
  );
}

/// Centered message for lists with nothing in them.
class EmptyState extends StatelessWidget {
  const EmptyState({required this.title, required this.hint, super.key});

  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 12),
      child: Column(
        children: [
          Text(title, style: theme.text.navTitle, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(
            hint,
            style: theme.text.caption.copyWith(fontSize: 15),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// What sits at the bottom of a screen that is not a tab: the main action (if
/// any) and, under it, the way out ("Cancelar"), both where the thumb rests.
class BottomActions extends StatelessWidget {
  const BottomActions({
    required this.exitLabel,
    this.primary,
    this.onExit,
    super.key,
  });

  /// The main button, or null when the screen has none.
  final Widget? primary;

  /// "Cancelar" on a form, "Atrás" when there is nothing to save.
  final String exitLabel;

  /// Defaults to closing the screen (through `maybePop`, so a form with
  /// something typed asks before discarding).
  final VoidCallback? onExit;

  @override
  Widget build(BuildContext context) {
    final exit = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: KentaMetrics.minTarget),
      child: Center(
        child: TextLinkButton(
          label: exitLabel,
          onPressed: onExit ?? () => Navigator.of(context).maybePop(),
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (primary != null) ...[primary!, const SizedBox(height: 4)],
        exit,
      ],
    );
  }
}

/// The header most screens start with: a large title. [backLabel] adds a back
/// link on top, only for screens that have no bottom button for it.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    required this.title,
    this.backLabel,
    this.onBack,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? subtitle;
  final String? backLabel;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (backLabel != null)
          KentaNavBar(
            leading: BackLink(
              label: backLabel!,
              onPressed: onBack ?? () => Navigator.of(context).maybePop(),
            ),
          )
        else
          const SizedBox(height: 12),
        const SizedBox(height: 4),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: LargeTitle(title),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: theme.text.subtitle.copyWith(fontSize: 17)),
        ],
        const SizedBox(height: 16),
      ],
    );
  }
}

/// The most whole digits an amount can have (999,999,999.99 at most): more
/// than any shared expense, and still readable in a list row.
const int kMaxAmountDigits = 9;

/// Small boxed numeric field for rows ("what Ana paid", "% for Luis").
class BoxField extends StatelessWidget {
  const BoxField({
    required this.controller,
    required this.semanticLabel,
    required this.decimals,
    required this.onChanged,
    this.maxWholeDigits = kMaxAmountDigits,
    this.suffix,
    this.hint = '',
    this.width = 112,
    super.key,
  });

  final TextEditingController controller;
  final String semanticLabel;
  final int decimals;
  final int maxWholeDigits;
  final ValueChanged<String> onChanged;
  final String? suffix;
  final String hint;
  final double width;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    return SizedBox(
      width: width,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.palette.segmentTrack,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Expanded(
                child: KentaTextField(
                  controller: controller,
                  semanticLabel: semanticLabel,
                  hint: hint,
                  textAlign: TextAlign.end,
                  keyboardType: TextInputType.numberWithOptions(
                    decimal: decimals > 0,
                  ),
                  inputFormatters: [
                    DecimalTextInputFormatter(
                      decimals: decimals,
                      maxWholeDigits: maxWholeDigits,
                    ),
                  ],
                  style: theme.text.rowTitle.copyWith(fontSize: 17),
                  onChanged: onChanged,
                ),
              ),
              if (suffix != null) ...[
                const SizedBox(width: 4),
                Text(suffix!, style: theme.text.caption.copyWith(fontSize: 15)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Selectable pill (categories).
class ChoicePill extends StatelessWidget {
  const ChoicePill({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final palette = theme.palette;
    return Pressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: label,
      child: Center(
        widthFactor: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected ? palette.brandMoss : palette.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? palette.brandMoss : palette.cardBorder,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              label,
              style: theme.text.chip.copyWith(
                fontSize: 14,
                color: selected ? palette.onBrand : palette.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks before a form that has something typed in it is closed (the Cancel
/// button and the system back gesture alike). With [dirty] false it does not
/// get in the way. Close with `Navigator.maybePop`, not `pop`.
class DiscardGuard extends StatefulWidget {
  const DiscardGuard({required this.dirty, required this.child, super.key});

  final bool dirty;
  final Widget child;

  @override
  State<DiscardGuard> createState() => _DiscardGuardState();
}

class _DiscardGuardState extends State<DiscardGuard> {
  bool _confirmed = false;

  Future<void> _asked(bool didPop) async {
    if (didPop) return;
    final s = KentaStrings.of(context);
    final navigator = Navigator.of(context);
    final discard = await showKentaConfirm(
      context,
      title: s.discardTitle,
      message: s.discardMessage,
      confirmLabel: s.discardConfirm,
      cancelLabel: s.discardKeep,
      destructive: true,
    );
    if (!discard || !mounted) return;
    setState(() => _confirmed = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) navigator.pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _confirmed || !widget.dirty,
      onPopInvokedWithResult: (didPop, _) => _asked(didPop),
      child: widget.child,
    );
  }
}
