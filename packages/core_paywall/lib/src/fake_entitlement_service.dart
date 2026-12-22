import 'entitlement_service.dart';

/// Servicio en memoria para tests y desarrollo. No toca ninguna tienda.
///
/// [nextPurchase] y [nextRestore] fijan qué responde la siguiente llamada;
/// [purchaseDelay] permite ver el estado "ocupado".
class FakeEntitlementService extends EntitlementService {
  FakeEntitlementService({
    this._pro = false,
    this._price = r'$3.99',
    this.nextPurchase = PurchaseOutcome.unlocked,
    this.nextRestore = PurchaseOutcome.nothingToRestore,
    this.purchaseDelay = Duration.zero,
  });

  bool _pro;
  bool _busy = false;
  final String? _price;

  PurchaseOutcome nextPurchase;
  PurchaseOutcome nextRestore;
  Duration purchaseDelay;

  /// Cuántas veces se pidió comprar / restaurar (para los tests).
  int purchaseCalls = 0;
  int restoreCalls = 0;

  @override
  bool get isPro => _pro;

  @override
  String? get price => _price;

  @override
  bool get busy => _busy;

  /// Cambia el estado desde fuera, como si la tienda lo hubiera confirmado.
  set pro(bool value) {
    if (_pro == value) return;
    _pro = value;
    notifyListeners();
  }

  @override
  Future<void> start() async {}

  @override
  Future<PurchaseOutcome> purchase() async {
    purchaseCalls++;
    if (_pro) return PurchaseOutcome.alreadyUnlocked;
    return _run(nextPurchase);
  }

  @override
  Future<PurchaseOutcome> restore() async {
    restoreCalls++;
    return _run(nextRestore);
  }

  Future<PurchaseOutcome> _run(PurchaseOutcome outcome) async {
    _busy = true;
    notifyListeners();
    if (purchaseDelay > Duration.zero) {
      await Future<void>.delayed(purchaseDelay);
    }
    _busy = false;
    if (outcome == PurchaseOutcome.unlocked) _pro = true;
    notifyListeners();
    return outcome;
  }
}
