import 'package:flutter/widgets.dart';

import '../icons/kenta_icon.dart';
import '../motion/pressable.dart';
import '../theme/kenta_theme.dart';
import 'cards.dart';

/// Card that holds an input: a [label] on the left and the field filling the
/// rest of the row ("Concepto  Cena en Olón").
class InputCard extends StatelessWidget {
  const InputCard({required this.child, this.label, super.key});

  final String? label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta.onCard;
    return InsetCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
      child: Row(
        children: [
          if (label != null) ...[
            Text(label!, style: theme.text.body),
            const SizedBox(width: 16),
          ],
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// Small card with a caption above a value and a chevron ("Pagó · Tú ›"):
/// opens a picker when tapped.
class SelectCard extends StatelessWidget {
  const SelectCard({
    required this.label,
    required this.value,
    required this.onTap,
    this.semanticLabel,
    super.key,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta.onCard;
    return Pressable(
      onTap: onTap,
      semanticLabel: semanticLabel ?? '$label: $value',
      minSize: 56,
      child: InsetCard(
        padding: const EdgeInsets.fromLTRB(16, 10, 14, 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: theme.text.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    value,
                    style: theme.text.rowTitle.copyWith(fontSize: 17),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            KentaIconView(
              KentaIcon.chevronRight,
              color: theme.palette.chevron,
              size: 14,
            ),
          ],
        ),
      ),
    );
  }
}

/// Plain-text action of a navigation bar ("Cancelar", "Listo").
class NavAction extends StatelessWidget {
  const NavAction({
    required this.label,
    required this.onPressed,
    this.bold = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    return Pressable(
      onTap: onPressed,
      semanticLabel: label,
      child: Center(
        widthFactor: 1,
        child: Text(
          label,
          style: theme.text.body.copyWith(
            color: theme.palette.accentText,
            fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

/// A row with a text field inside a list (member names, amounts per person).
class FieldRowShell extends StatelessWidget {
  const FieldRowShell({
    required this.child,
    this.leading,
    this.trailing,
    super.key,
  });

  final Widget? leading;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 14)],
          Expanded(child: child),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}
