import 'dart:async';

import 'package:flutter/widgets.dart';

import '../motion/pressable.dart';
import '../theme/kenta_theme.dart';
import '../tokens/motion.dart';

/// A short message at the bottom with an optional action ("Deshacer").
///
/// One at a time: showing a new one replaces the previous. It disappears by
/// itself after [duration] and never blocks the screen under it.
abstract final class KentaToast {
  static OverlayEntry? _entry;
  static Timer? _timer;

  static void show(
    BuildContext context, {
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 6),
  }) {
    hide();
    final overlay = Overlay.of(context, rootOverlay: true);
    final theme = context.kenta;
    final entry = OverlayEntry(
      builder: (context) => KentaTheme(
        mode: theme.isDark ? KentaThemeMode.dark : KentaThemeMode.light,
        child: _ToastView(
          message: message,
          actionLabel: actionLabel,
          onAction: () {
            hide();
            onAction?.call();
          },
        ),
      ),
    );
    _entry = entry;
    overlay.insert(entry);
    _timer = Timer(duration, hide);
  }

  static void hide() {
    _timer?.cancel();
    _timer = null;
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
  }
}

class _ToastView extends StatelessWidget {
  const _ToastView({
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final reduced = KentaMotion.reduced(context);
    final bar = Semantics(
      liveRegion: true,
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.palette.brandDeep,
          borderRadius: BorderRadius.circular(14),
          border: theme.palette.isDark
              ? Border.all(color: theme.palette.cardBorder)
              : null,
          boxShadow: const [
            BoxShadow(
              color: Color(0x40000000),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 6, 4),
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    message,
                    style: theme.text.body.copyWith(
                      fontSize: 15,
                      color: theme.palette.cream,
                    ),
                  ),
                ),
              ),
              if (actionLabel != null)
                Pressable(
                  onTap: onAction,
                  semanticLabel: actionLabel,
                  child: Center(
                    widthFactor: 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        actionLabel!,
                        style: theme.text.body.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: theme.palette.cream,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    return Positioned(
      left: 16,
      right: 16,
      bottom: MediaQuery.paddingOf(context).bottom + 92,
      child: reduced
          ? bar
          : TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: KentaMotion.pop,
              curve: KentaMotion.popCurve,
              builder: (context, t, child) => Opacity(
                opacity: t.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, 16 * (1 - t)),
                  child: child,
                ),
              ),
              child: bar,
            ),
    );
  }
}
