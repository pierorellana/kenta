import 'package:flutter/widgets.dart';

import '../icons/kenta_icon.dart';
import '../motion/pressable.dart';
import '../theme/kenta_theme.dart';
import '../tokens/metrics.dart';

/// Filled pill button, moss green with a soft shadow. The main action of a
/// screen. [onPressed] null shows it disabled (faded, no shadow).
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.hero = false,
    this.semanticLabel,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  /// Icon shown before the label.
  final KentaIcon? icon;

  /// 56 px tall instead of 52 (Welcome and Paywall).
  final bool hero;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final enabled = onPressed != null;
    final height = hero
        ? KentaMetrics.heroButtonHeight
        : KentaMetrics.buttonHeight;
    return Pressable(
      onTap: onPressed,
      semanticLabel: semanticLabel ?? label,
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.palette.brandMoss,
            borderRadius: BorderRadius.circular(height / 2),
            boxShadow: enabled
                ? KentaMetrics.buttonShadows(theme.palette)
                : null,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    KentaIconView(
                      icon!,
                      color: theme.palette.onBrand,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      style: theme.text.button,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mint pill button for secondary actions ("Restaurar", "Editar").
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.semanticLabel,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final KentaIcon? icon;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final enabled = onPressed != null;
    return Pressable(
      onTap: onPressed,
      semanticLabel: semanticLabel ?? label,
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.palette.mint,
            borderRadius: BorderRadius.circular(KentaMetrics.buttonHeight / 2),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: KentaMetrics.buttonHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    KentaIconView(icon!, color: theme.palette.onMint, size: 20),
                    const SizedBox(width: 10),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      style: theme.text.button.copyWith(
                        color: theme.palette.onMint,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Plain text link ("Restaurar compra", "Ahora no"). 44 px tall to touch.
class TextLinkButton extends StatelessWidget {
  const TextLinkButton({
    required this.label,
    required this.onPressed,
    this.color,
    this.semanticLabel,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    return Pressable(
      onTap: onPressed,
      semanticLabel: semanticLabel ?? label,
      child: Center(
        widthFactor: 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Text(
            label,
            style: theme.text.link.copyWith(
              color: color ?? theme.palette.accentText,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

/// Round 44 px button with a translucent "glass" fill and an icon (close,
/// share, add). [semanticLabel] is required: it has no visible text.
class GlassCircleButton extends StatelessWidget {
  const GlassCircleButton({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.iconSize = 18,
    this.size = KentaMetrics.circleButton,
    super.key,
  });

  final KentaIcon icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final double iconSize;

  /// Diameter. 44 px in a header; 56 px when it sits next to a main button.
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    return Pressable(
      onTap: onPressed,
      semanticLabel: semanticLabel,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: theme.palette.glass,
        ),
        child: KentaIconView(
          icon,
          color: theme.palette.textOnGradient,
          size: iconSize,
        ),
      ),
    );
  }
}
