import 'package:flutter/widgets.dart';

import '../icons/kenta_icon.dart';
import '../motion/pressable.dart';
import '../theme/kenta_theme.dart';

/// Top bar: [leading] on the left (usually a [BackLink]), an optional centred
/// [title] and [trailing] on the right. 44 px tall.
class KentaNavBar extends StatelessWidget {
  const KentaNavBar({this.leading, this.title, this.trailing, super.key});

  final Widget? leading;
  final String? title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 72),
              child: Semantics(
                header: true,
                child: Text(
                  title!,
                  style: theme.text.navTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          // The back link gives way (with "…") instead of overflowing when the
          // name of the previous screen is long.
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: leading,
                ),
              ),
              ?trailing,
            ],
          ),
        ],
      ),
    );
  }
}

/// "‹ Grupos": chevron and the name of the previous screen.
class BackLink extends StatelessWidget {
  const BackLink({
    required this.label,
    required this.onPressed,
    this.semanticLabel,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    return Pressable(
      onTap: onPressed,
      semanticLabel: semanticLabel ?? label,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          KentaIconView(
            KentaIcon.back,
            color: theme.palette.accentText,
            size: 20,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.text.body.copyWith(color: theme.palette.accentText),
            ),
          ),
        ],
      ),
    );
  }
}
