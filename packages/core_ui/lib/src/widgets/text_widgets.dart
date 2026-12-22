import 'package:flutter/widgets.dart';

import '../motion/entrances.dart';
import '../theme/kenta_theme.dart';

/// Screen title (34 px bold). Flips in on entrance when [animate] is true.
/// Announced as a heading.
class LargeTitle extends StatelessWidget {
  const LargeTitle(
    this.text, {
    this.animate = true,
    this.delay = Duration.zero,
    this.style,
    this.textAlign,
    super.key,
  });

  final String text;
  final bool animate;
  final Duration delay;

  /// Replaces the default style (for example the 32 px Paywall title).
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final title = Semantics(
      header: true,
      child: Text(
        text,
        style: style ?? context.kenta.text.largeTitle,
        textAlign: textAlign,
      ),
    );
    return animate ? FlipIn(delay: delay, child: title) : title;
  }
}

/// How big an amount is drawn.
enum AmountSize { hero, price, balance, card }

/// A formatted amount ("-$13.75") already built by `MoneyFormatter`. This
/// widget never formats money: it only draws the text.
class AmountText extends StatelessWidget {
  const AmountText(
    this.text, {
    this.size = AmountSize.card,
    this.color,
    this.animate = false,
    this.delay = Duration.zero,
    this.semanticLabel,
    super.key,
  });

  final String text;
  final AmountSize size;
  final Color? color;
  final bool animate;
  final Duration delay;

  /// Spoken text when the visual one reads badly ("-$13.75").
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final styles = context.kenta.text;
    var style = switch (size) {
      AmountSize.hero => styles.amountHero,
      AmountSize.price => styles.amountPrice,
      AmountSize.balance => styles.amountBalance,
      AmountSize.card => styles.amountCard,
    };
    if (color != null) style = style.copyWith(color: color);
    Widget child = Semantics(
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: Text(text, style: style),
    );
    if (animate) child = FlipIn(delay: delay, child: child);
    return child;
  }
}

/// Small uppercase caption above a card ("TUS GRUPOS"), with an optional
/// [trailing] widget on the right ("Faltan 3 pagos").
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.text, {this.trailing, super.key});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final styles = context.kenta.text;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(text.toUpperCase(), style: styles.sectionHeader),
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 12),
              // The trailing part keeps its natural size (right edge), but
              // never takes more than half the row so the title stays legible.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: constraints.maxWidth / 2),
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  widthFactor: 1,
                  child: trailing,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
