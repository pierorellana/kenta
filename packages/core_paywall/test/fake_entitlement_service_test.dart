import 'package:core_paywall/core_paywall.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Fake unlocks on a successful purchase and notifies', () async {
    final service = FakeEntitlementService();
    var notified = 0;
    service.addListener(() => notified++);
    expect(service.isPro, isFalse);
    expect(await service.purchase(), PurchaseOutcome.unlocked);
    expect(service.isPro, isTrue);
    expect(notified, greaterThan(0));
    expect(await service.purchase(), PurchaseOutcome.alreadyUnlocked);
    expect(service.purchaseCalls, 2);
  });

  test('Fake keeps locked when the outcome is not unlocked', () async {
    final service = FakeEntitlementService(
      nextPurchase: PurchaseOutcome.cancelled,
    );
    expect(await service.purchase(), PurchaseOutcome.cancelled);
    expect(service.isPro, isFalse);
  });

  test('Unlocked service is always Pro and has no price', () async {
    final service = UnlockedEntitlementService();
    expect(service.isPro, isTrue);
    expect(service.price, isNull);
    expect(await service.purchase(), PurchaseOutcome.alreadyUnlocked);
  });
}
