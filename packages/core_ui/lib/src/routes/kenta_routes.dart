import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../motion/pressable.dart';
import '../theme/kenta_theme.dart';
import '../tokens/metrics.dart';
import '../tokens/motion.dart';

/// A screen pushed on top of another: it slides in from the right while the
/// one below drifts left a little (iOS style, 500 ms). With "reduce motion"
/// it just appears.
class KentaPageRoute<T> extends PageRouteBuilder<T> {
  KentaPageRoute({required WidgetBuilder builder, super.settings})
    : super(
        pageBuilder: (context, _, _) => builder(context),
        transitionDuration: KentaMotion.screen,
        reverseTransitionDuration: KentaMotion.screen,
        transitionsBuilder: _slideFromRight,
      );

  /// The animation the "swipe to go back" gesture drives by hand.
  AnimationController? get swipeController => controller;

  static Widget _slideFromRight(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondary,
    Widget child,
  ) {
    if (KentaMotion.reduced(context)) {
      return _IgnoreWhenCovered(secondary: secondary, child: child);
    }
    final curved = CurvedAnimation(
      parent: animation,
      curve: KentaMotion.screenCurve,
      reverseCurve: Curves.easeInCubic,
    );
    final below = CurvedAnimation(
      parent: secondary,
      curve: KentaMotion.screenCurve,
      reverseCurve: Curves.easeInCubic,
    );
    return SlideTransition(
      // The screen underneath drifts left a quarter of its width as the new
      // one covers it (secondary goes 0 -> 1 while it is covered).
      position: Tween(
        begin: Offset.zero,
        end: const Offset(-0.25, 0),
      ).animate(below),
      child: SlideTransition(
        position: Tween(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(curved),
        child: _IgnoreWhenCovered(
          secondary: secondary,
          child: EdgeSwipeBack(child: child),
        ),
      ),
    );
  }
}

/// A screen does not react to touches while another one is on top of it or
/// moving over it. Without this, a quick double tap on a row would open the
/// same screen twice (the second tap lands on the part of the page the new
/// one has not covered yet).
class _IgnoreWhenCovered extends StatelessWidget {
  const _IgnoreWhenCovered({required this.secondary, required this.child});

  final Animation<double> secondary;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: secondary,
      builder: (context, child) => IgnorePointer(
        ignoring: secondary.status != AnimationStatus.dismissed,
        child: child,
      ),
      child: child,
    );
  }
}

/// A screen that rises from the bottom (create group, new expense): it is
/// closed with "Cancelar", not with a back arrow.
class KentaModalRoute<T> extends PageRouteBuilder<T> {
  KentaModalRoute({required WidgetBuilder builder, super.settings})
    : super(
        pageBuilder: (context, _, _) => builder(context),
        transitionDuration: KentaMotion.screen,
        reverseTransitionDuration: KentaMotion.screen,
        fullscreenDialog: true,
        transitionsBuilder: _slideUp,
      );

  static Widget _slideUp(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondary,
    Widget child,
  ) {
    if (KentaMotion.reduced(context)) {
      return _IgnoreWhenCovered(secondary: secondary, child: child);
    }
    final curved = CurvedAnimation(
      parent: animation,
      curve: KentaMotion.screenCurve,
      reverseCurve: Curves.easeInCubic,
    );
    return SlideTransition(
      position: Tween(
        begin: const Offset(0, 1),
        end: Offset.zero,
      ).animate(curved),
      child: _IgnoreWhenCovered(secondary: secondary, child: child),
    );
  }
}

/// Bottom sheet with rounded top corners and a dim barrier.
class KentaSheetRoute<T> extends PopupRoute<T> {
  KentaSheetRoute({required this.builder, required this.dismissLabel});

  final WidgetBuilder builder;
  final String dismissLabel;

  @override
  Color? get barrierColor => const Color(0x66000000);

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => dismissLabel;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 350);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final theme = context.kenta;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.palette.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                SizedBox(
                  width: 36,
                  height: 5,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: theme.palette.onCard.divider,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                Flexible(
                  child: KentaCardTheme(child: Builder(builder: builder)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (KentaMotion.reduced(context)) return child;
    return SlideTransition(
      position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(
        CurvedAnimation(
          parent: animation,
          curve: KentaMotion.screenCurve,
          reverseCurve: Curves.easeInCubic,
        ),
      ),
      child: child,
    );
  }
}

/// Shows a bottom sheet with [builder] and returns what it pops with.
Future<T?> showKentaSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  required String dismissLabel,
}) =>
    Navigator.of(context)
        .push(KentaSheetRoute<T>(builder: builder, dismissLabel: dismissLabel));

/// Title of a sheet.
class SheetTitle extends StatelessWidget {
  const SheetTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 14, 24, 8),
    child: Semantics(
      header: true,
      child: Text(text, style: context.kenta.text.navTitle),
    ),
  );
}

class _ConfirmRoute extends PopupRoute<bool> {
  _ConfirmRoute({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.destructive,
  });

  final String title;
  final String? message;
  final String confirmLabel;
  final String cancelLabel;
  final bool destructive;

  @override
  Color? get barrierColor => const Color(0x66000000);

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => cancelLabel;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 250);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    // The card is titanium in the dark theme: its content uses `onCard`.
    final cardColor = context.kenta.palette.card;
    final theme = KentaThemeData(context.kenta.palette.onCard);
    final palette = theme.palette;
    Widget action(
      String label,
      bool value, {
      bool strong = false,
      Color? color,
    }) => Pressable(
      onTap: () => Navigator.of(context).pop(value),
      semanticLabel: label,
      minSize: 48,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            label,
            style: theme.text.body.copyWith(
              fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
              color: color ?? palette.accentText,
            ),
          ),
        ),
      ),
    );
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Semantics(
            scopesRoute: true,
            explicitChildNodes: true,
            namesRoute: true,
            label: title,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(
                  KentaMetrics.cardRadius + 4,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: theme.text.navTitle,
                      textAlign: TextAlign.center,
                    ),
                    if (message != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        message!,
                        style: theme.text.caption.copyWith(fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 1,
                      width: double.infinity,
                      child: ColoredBox(color: palette.divider),
                    ),
                    action(
                      confirmLabel,
                      true,
                      strong: true,
                      color: destructive ? palette.negative : null,
                    ),
                    SizedBox(
                      height: 1,
                      width: double.infinity,
                      child: ColoredBox(color: palette.divider),
                    ),
                    action(cancelLabel, false),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (KentaMotion.reduced(context)) return child;
    return FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween(begin: 0.94, end: 1.0).animate(
          CurvedAnimation(parent: animation, curve: KentaMotion.popCurve),
        ),
        child: child,
      ),
    );
  }
}

/// Asks the user to confirm something. Returns `true` only if they chose
/// [confirmLabel]; closing the dialog any other way returns `false`.
Future<bool> showKentaConfirm(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required String cancelLabel,
  String? message,
  bool destructive = false,
}) async {
  final result = await Navigator.of(context).push(
    _ConfirmRoute(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      destructive: destructive,
    ),
  );
  return result ?? false;
}

/// Width of the strip at the left edge that starts the "swipe to go back"
/// gesture (iOS). Wide enough for a thumb, narrow enough not to steal taps.
const double kEdgeSwipeWidth = 20;

/// iOS "swipe from the left edge to go back" for a [KentaPageRoute]: the page
/// follows the finger and, on release, either goes away or springs back. It
/// only exists on iOS (Android has the system back gesture), only when the
/// route can be popped, and never with a right-to-left language.
class EdgeSwipeBack extends StatefulWidget {
  const EdgeSwipeBack({required this.child, super.key});

  final Widget child;

  @override
  State<EdgeSwipeBack> createState() => _EdgeSwipeBackState();
}

class _EdgeSwipeBackState extends State<EdgeSwipeBack> {
  ModalRoute<dynamic>? _route;
  NavigatorState? _navigator;
  bool _active = false;

  AnimationController? get _controller {
    final route = _route;
    return route is KentaPageRoute ? route.swipeController : null;
  }

  bool get _canStart {
    final route = _route;
    final navigator = _navigator;
    if (route == null || navigator == null || _controller == null) return false;
    return route.isCurrent &&
        !route.isFirst &&
        route.popDisposition != RoutePopDisposition.doNotPop &&
        !navigator.userGestureInProgress &&
        !_controller!.isAnimating;
  }

  void _start(DragStartDetails details) {
    if (!_canStart) return;
    _active = true;
    _navigator!.didStartUserGesture();
  }

  void _update(DragUpdateDetails details) {
    if (!_active) return;
    final width = context.size?.width ?? 1;
    _controller!.value -= details.primaryDelta! / width;
  }

  void _end(DragEndDetails details) {
    if (!_active) return;
    _active = false;
    final controller = _controller!;
    final navigator = _navigator!;
    final width = context.size?.width ?? 1;
    final velocity = details.velocity.pixelsPerSecond.dx / width;
    final pop = velocity.abs() > 1 ? velocity > 0 : controller.value < 0.5;
    const duration = Duration(milliseconds: 250);
    if (pop) {
      // Pop first so the route's own reverse animation takes over from where
      // the finger left it.
      navigator.pop();
    } else {
      controller.animateTo(1, duration: duration, curve: Curves.easeOut);
    }
    if (controller.isAnimating) {
      void listener(AnimationStatus status) {
        if (status == AnimationStatus.completed ||
            status == AnimationStatus.dismissed) {
          controller.removeStatusListener(listener);
          navigator.didStopUserGesture();
        }
      }

      controller.addStatusListener(listener);
    } else {
      navigator.didStopUserGesture();
    }
  }

  void _cancel() => _end(DragEndDetails());

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    _navigator = Navigator.maybeOf(context);
  }

  @override
  Widget build(BuildContext context) {
    final ltr = Directionality.of(context) == TextDirection.ltr;
    if (defaultTargetPlatform != TargetPlatform.iOS || !ltr) {
      return widget.child;
    }
    return Stack(
      children: [
        Positioned.fill(child: widget.child),
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: kEdgeSwipeWidth,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            excludeFromSemantics: true,
            onHorizontalDragStart: _start,
            onHorizontalDragUpdate: _update,
            onHorizontalDragEnd: _end,
            onHorizontalDragCancel: _cancel,
          ),
        ),
      ],
    );
  }
}
