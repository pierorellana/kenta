import 'package:core_l10n/core_l10n.dart';
import 'package:core_paywall/core_paywall.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';

import '../scope.dart';

/// Makes sure Pro is unlocked before using [feature]. If it is not, shows
/// the Paywall and returns whether the person unlocked it there.
///
/// This is the only door to the Paywall: it appears when someone creates a
/// third group or touches a Pro feature, never on its own.
Future<bool> ensurePro(BuildContext context, ProFeature? feature) async {
  final entitlement = context.entitlement;
  if (entitlement.isPro) return true;
  final s = KentaStrings.of(context);
  final unlocked = await Navigator.of(context).push<bool>(
    KentaModalRoute<bool>(builder: (_) => PaywallScreen(reason: feature)),
  );
  final isPro = (unlocked ?? false) || entitlement.isPro;
  if (isPro && context.mounted) {
    KentaToast.show(context, message: s.purchaseDone);
  }
  return isPro;
}

/// What to tell the person after a purchase or a restore that did not unlock
/// anything. Empty when there is nothing to say (cancelled).
String outcomeMessage(KentaStrings s, PurchaseOutcome outcome) =>
    switch (outcome) {
      PurchaseOutcome.pending => s.purchasePending,
      PurchaseOutcome.storeUnavailable => s.purchaseStoreUnavailable,
      PurchaseOutcome.productNotFound => s.purchaseProductNotFound,
      PurchaseOutcome.nothingToRestore => s.restoreNothing,
      PurchaseOutcome.failed => s.purchaseFailed,
      PurchaseOutcome.alreadyUnlocked => s.purchaseAlready,
      PurchaseOutcome.unlocked => s.purchaseDone,
      PurchaseOutcome.cancelled => '',
    };

/// 10 · Desbloquear Pro: one screen with the benefits, the store's price and
/// "Restaurar compra". No countdowns, no tricks.
class PaywallScreen extends StatefulWidget {
  const PaywallScreen({required this.reason, super.key});

  /// What the person tried to use; null when they came on their own (Ajustes).
  final ProFeature? reason;

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  String? _message;

  String _reasonText(KentaStrings s) => switch (widget.reason) {
    null => s.paywallReasonGeneric,
    ProFeature.unlimitedGroups => s.paywallLead(kFreeGroupLimit),
    ProFeature.pdfSummary => s.paywallReasonPdf,
    ProFeature.multiCurrency => s.paywallReasonCurrency,
    ProFeature.receiptPhotos => s.paywallReasonReceipts,
    ProFeature.noWatermark => s.paywallReasonWatermark,
  };

  Future<void> _run(Future<PurchaseOutcome> Function() action) async {
    final s = KentaStrings.of(context);
    setState(() => _message = null);
    final outcome = await action();
    if (!mounted) return;
    switch (outcome) {
      case PurchaseOutcome.unlocked || PurchaseOutcome.alreadyUnlocked:
        Navigator.of(context).pop(true);
      case PurchaseOutcome.cancelled:
        break;
      default:
        setState(() => _message = outcomeMessage(s, outcome));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final s = KentaStrings.of(context);
    final entitlement = context.entitlement;
    return ListenableBuilder(
      listenable: entitlement,
      builder: (context, _) {
        final price = entitlement.price;
        final busy = entitlement.busy;
        return KentaScaffold(
          backdrop: KentaBackdropStyle.hero,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: GlassCircleButton(
                  icon: KentaIcon.close,
                  semanticLabel: s.close,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
              const SizedBox(height: 8),
              const Center(child: KentaLogo(size: 72)),
              const SizedBox(height: 16),
              Center(
                child: LargeTitle(
                  s.proTitle,
                  textAlign: TextAlign.center,
                  style: theme.text.largeTitle.copyWith(fontSize: 32),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: Text(
                    _reasonText(s),
                    textAlign: TextAlign.center,
                    style: theme.text.lead.copyWith(
                      color: theme.palette.isDark
                          ? theme.palette.textOnGradient
                          : const Color(0xFF2C2C2E),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              if (price != null)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: AmountText(price, size: AmountSize.price),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        '${s.oneTimePayment}\n${s.noSubscription}',
                        style: theme.text.caption.copyWith(fontSize: 14),
                      ),
                    ),
                  ],
                ),
              SizedBox(height: price != null ? 24 : 4),
              FeatureList(
                items: [
                  (icon: KentaIcon.check, text: s.proBenefitGroups),
                  (icon: KentaIcon.check, text: s.proBenefitPdf),
                  (icon: KentaIcon.check, text: s.proBenefitMore),
                  (icon: KentaIcon.check, text: s.proBenefitForever),
                ],
              ),
              if (_message != null) ...[
                const SizedBox(height: 16),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _message!,
                    textAlign: TextAlign.center,
                    style: theme.text.caption.copyWith(
                      fontSize: 15,
                      color: theme.palette.negative,
                    ),
                  ),
                ),
              ],
            ],
          ),
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PrimaryButton(
                label: price == null ? s.unlockNoPrice : s.unlockFor(price),
                hero: true,
                onPressed: busy ? null : () => _run(entitlement.purchase),
              ),
              const SizedBox(height: 10),
              Text(
                s.paywallNote,
                textAlign: TextAlign.center,
                style: theme.text.caption.copyWith(fontSize: 14),
              ),
              TextLinkButton(
                label: s.restorePurchase,
                onPressed: busy ? null : () => _run(entitlement.restore),
              ),
            ],
          ),
        );
      },
    );
  }
}
