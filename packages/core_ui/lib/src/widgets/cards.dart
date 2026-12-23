import 'package:flutter/widgets.dart';

import '../icons/kenta_icon.dart';
import '../motion/pressable.dart';
import '../theme/kenta_theme.dart';
import '../tokens/metrics.dart';
import '../tokens/motion.dart';

/// White rounded card with a hairline border and the soft card shadow.
class InsetCard extends StatelessWidget {
  const InsetCard({
    required this.child,
    this.padding = const EdgeInsets.all(18),
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final palette = context.kenta.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(KentaMetrics.cardRadius),
        border: Border.all(color: palette.cardBorder),
        boxShadow: KentaMetrics.cardShadows(palette),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// A card that stacks [children] (usually [ListRow]s) with hairline dividers
/// between them. The divider starts after [dividerIndent] so it clears the
/// avatar, like iOS grouped lists.
class InsetList extends StatelessWidget {
  const InsetList({required this.children, this.dividerIndent = 70, super.key});

  final List<Widget> children;
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    final palette = context.kenta.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(KentaMetrics.cardRadius),
        border: Border.all(color: palette.cardBorder),
        boxShadow: KentaMetrics.cardShadows(palette),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(KentaMetrics.cardRadius - 1),
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                Padding(
                  padding: EdgeInsetsDirectional.only(start: dividerIndent),
                  child: SizedBox(
                    height: 1,
                    width: double.infinity,
                    child: ColoredBox(color: palette.divider),
                  ),
                ),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// One row of a list: [leading] (avatar, ring), title, subtitle and
/// [trailing] (amount, ring). At least 44 px tall. Tappable when [onTap] is set.
class ListRow extends StatelessWidget {
  const ListRow({
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.showChevron = false,
    this.dimmed = false,
    this.dense = false,
    this.onTap,
    this.semanticLabel,
    this.action,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final bool showChevron;

  /// Fades the row (300 ms), for payments already marked as done.
  final bool dimmed;

  /// Less vertical padding (6 instead of 14), for lists of people that sit
  /// next to other fields. The row stays at least 56 px tall.
  final bool dense;
  final VoidCallback? onTap;

  /// Spoken description of the whole row (title, subtitle, amount).
  final String? semanticLabel;

  /// A second control at the end of the row ("Recordar"). It sits outside the
  /// tappable part, so it keeps its own label and target.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final reduced = KentaMotion.reduced(context);
    Widget row = Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: dense ? 6 : 14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: LayoutBuilder(
          builder: (context, box) => Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 14)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: theme.text.rowTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          subtitle!,
                          style: theme.text.caption.copyWith(fontSize: 14),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                // Takes only the width it needs, up to half the row, and shrinks
                // instead of overflowing when a huge amount meets a long title.
                // It wins the space over the title (an amount cut short is worse
                // than a title cut short).
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: box.maxWidth * 0.5),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: trailing,
                  ),
                ),
              ],
              if (showChevron) ...[
                const SizedBox(width: 10),
                KentaIconView(
                  KentaIcon.chevronRight,
                  color: theme.palette.chevron,
                  size: 14,
                ),
              ],
            ],
          ),
        ),
      ),
    );
    row = AnimatedOpacity(
      opacity: dimmed ? 0.55 : 1,
      duration: reduced ? Duration.zero : KentaMotion.rowFade,
      child: row,
    );
    if (onTap == null) return row;
    final tappable = Pressable(
      onTap: onTap,
      semanticLabel: semanticLabel,
      child: row,
    );
    if (action == null) return tappable;
    return Row(
      children: [
        Expanded(child: tappable),
        Padding(padding: const EdgeInsets.only(right: 4), child: action),
      ],
    );
  }
}

/// Card with short lines of "icon + text" (Welcome: "Funciona sin internet").
class FeatureList extends StatelessWidget {
  const FeatureList({required this.items, super.key});

  final List<({KentaIcon icon, String text})> items;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    return InsetCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              SizedBox(
                height: 1,
                width: double.infinity,
                child: ColoredBox(color: theme.palette.divider),
              ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Row(
                children: [
                  KentaIconView(
                    items[i].icon,
                    color: theme.palette.brandMoss,
                    size: 22,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        items[i].text,
                        style: theme.text.body.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
