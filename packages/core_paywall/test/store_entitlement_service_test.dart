import 'dart:async';

import 'package:core_paywall/core_paywall.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryStore implements EntitlementStore {
  _MemoryStore();

  bool value = false;
  int writes = 0;

  @override
  Future<bool> isUnlocked() async => value;

  @override
  Future<void> setUnlocked(bool unlocked) async {
    value = unlocked;
    writes++;
  }
}

class _FakeGateway implements StoreGateway {
  final controller = StreamController<List<StorePurchase>>.broadcast();
  bool available = true;
  StoreProduct? catalog = const StoreProduct(
    id: kProProductId,
    price: r'$3.99',
  );
  bool opens = true;
  bool throwOnProduct = false;
  List<StorePurchase> afterBuy = const [];
  List<StorePurchase> afterRestore = const [];
  final completed = <StorePurchase>[];
  int buys = 0;
  int restores = 0;

  @override
  Stream<List<StorePurchase>> get purchases => controller.stream;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<StoreProduct?> product(String productId) async {
    if (throwOnProduct) throw StateError('offline');
    return catalog;
  }

  @override
  Future<bool> buy(StoreProduct product) async {
    buys++;
    scheduleMicrotask(() => controller.add(afterBuy));
    return opens;
  }

  @override
  Future<void> restore() async {
    restores++;
    scheduleMicrotask(() => controller.add(afterRestore));
  }

  @override
  Future<void> complete(StorePurchase purchase) async =>
      completed.add(purchase);
}

StorePurchase _p(StorePurchaseState state) =>
    StorePurchase(productId: kProProductId, state: state);

void main() {
  late _FakeGateway gateway;
  late _MemoryStore local;

  StoreEntitlementService make({Duration? timeout}) => StoreEntitlementService(
    store: gateway,
    local: local,
    restoreTimeout: timeout ?? const Duration(milliseconds: 50),
  );

  setUp(() {
    gateway = _FakeGateway();
    local = _MemoryStore();
  });

  test(
    'starts from the local copy without asking the store for purchases',
    () async {
      local.value = true;
      final service = make();
      await service.start();
      expect(service.isPro, isTrue);
      expect(gateway.restores, 0);
      expect(gateway.buys, 0);
    },
  );

  test(
    'the price is the one the store returns, and unknown until then',
    () async {
      gateway.catalog = const StoreProduct(id: kProProductId, price: '3,99 €');
      final service = make();
      expect(service.price, isNull);
      await service.start();
      await service.purchase().timeout(
        const Duration(milliseconds: 200),
        onTimeout: () => PurchaseOutcome.failed,
      );
      expect(service.price, '3,99 €');
    },
  );

  test('no price when the store is not available', () async {
    gateway.available = false;
    final service = make();
    await service.start();
    await pumpEventQueue();
    expect(service.price, isNull);
    expect(await service.purchase(), PurchaseOutcome.storeUnavailable);
    expect(service.isPro, isFalse);
  });

  test('a price lookup that throws does not break start-up', () async {
    gateway.throwOnProduct = true;
    final service = make();
    await service.start();
    await pumpEventQueue();
    expect(service.price, isNull);
    expect(service.isPro, isFalse);
  });

  test('buying unlocks, remembers it and confirms the purchase', () async {
    gateway.afterBuy = [_p(StorePurchaseState.purchased)];
    final service = make();
    await service.start();
    final notifications = <bool>[];
    service.addListener(() => notifications.add(service.isPro));

    expect(await service.purchase(), PurchaseOutcome.unlocked);

    expect(service.isPro, isTrue);
    expect(local.value, isTrue);
    expect(gateway.completed, hasLength(1));
    expect(service.busy, isFalse);
    expect(notifications, contains(true));
  });

  test('cancelling leaves everything locked', () async {
    gateway.afterBuy = [_p(StorePurchaseState.canceled)];
    final service = make();
    await service.start();
    expect(await service.purchase(), PurchaseOutcome.cancelled);
    expect(service.isPro, isFalse);
    expect(local.writes, 0);
  });

  test('a pending purchase does not unlock', () async {
    gateway.afterBuy = [_p(StorePurchaseState.pending)];
    final service = make();
    await service.start();
    expect(await service.purchase(), PurchaseOutcome.pending);
    expect(service.isPro, isFalse);
  });

  test('a store error is reported as failed', () async {
    gateway.afterBuy = [_p(StorePurchaseState.error)];
    final service = make();
    await service.start();
    expect(await service.purchase(), PurchaseOutcome.failed);
    expect(service.isPro, isFalse);
  });

  test('the payment sheet not opening is a failure', () async {
    gateway.opens = false;
    final service = make();
    await service.start();
    expect(await service.purchase(), PurchaseOutcome.failed);
  });

  test('a product the store does not know is reported', () async {
    gateway.catalog = null;
    final service = make();
    await service.start();
    expect(await service.purchase(), PurchaseOutcome.productNotFound);
    expect(gateway.buys, 0);
  });

  test('buying when already Pro does nothing', () async {
    local.value = true;
    final service = make();
    await service.start();
    expect(await service.purchase(), PurchaseOutcome.alreadyUnlocked);
    expect(gateway.buys, 0);
  });

  test('restore unlocks when the store returns the purchase', () async {
    gateway.afterRestore = [_p(StorePurchaseState.restored)];
    final service = make();
    await service.start();
    expect(await service.restore(), PurchaseOutcome.unlocked);
    expect(service.isPro, isTrue);
    expect(local.value, isTrue);
  });

  test('restore with nothing to restore says so after the wait', () async {
    final service = make();
    await service.start();
    expect(await service.restore(), PurchaseOutcome.nothingToRestore);
    expect(service.isPro, isFalse);
    expect(service.busy, isFalse);
  });

  test('restore without a store says so', () async {
    gateway.available = false;
    final service = make();
    await service.start();
    expect(await service.restore(), PurchaseOutcome.storeUnavailable);
  });

  test('a purchase the store delivers on its own also unlocks', () async {
    final service = make();
    await service.start();
    gateway.controller.add([_p(StorePurchaseState.purchased)]);
    await pumpEventQueue();
    expect(service.isPro, isTrue);
    expect(local.value, isTrue);
  });

  test('other products are ignored', () async {
    final service = make();
    await service.start();
    gateway.controller.add([
      const StorePurchase(
        productId: 'other',
        state: StorePurchaseState.purchased,
      ),
    ]);
    await pumpEventQueue();
    expect(service.isPro, isFalse);
  });

  test('losing the store never takes Pro away', () async {
    local.value = true;
    gateway.available = false;
    final service = make();
    await service.start();
    expect(await service.restore(), PurchaseOutcome.alreadyUnlocked);
    expect(service.isPro, isTrue);
  });

  test('start is safe to call twice', () async {
    final service = make();
    await service.start();
    await service.start();
    gateway.controller.add([_p(StorePurchaseState.purchased)]);
    await pumpEventQueue();
    expect(local.writes, 1);
  });
}
