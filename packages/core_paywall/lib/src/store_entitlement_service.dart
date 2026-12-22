import 'dart:async';

import 'entitlement_service.dart';
import 'plan.dart';
import 'store_gateway.dart';

/// La implementación real: habla con la tienda y recuerda el resultado en el
/// teléfono para funcionar sin internet.
///
/// - Al abrir la app solo lee la copia local (no pregunta a la tienda por
///   compras: iOS podría pedir iniciar sesión sin que nadie lo haya pedido).
/// - Las compras que la tienda entrega solas (Android al abrir, aprobaciones
///   familiares) también desbloquean.
/// - Nunca se quita Pro por no poder hablar con la tienda.
class StoreEntitlementService extends EntitlementService {
  StoreEntitlementService({
    required this._store,
    required this._local,
    this.restoreTimeout = const Duration(seconds: 12),
  });

  final StoreGateway _store;
  final EntitlementStore _local;

  /// Cuánto se espera a que la tienda devuelva compras antes de decir que
  /// no hay nada que restaurar.
  final Duration restoreTimeout;

  bool _pro = false;
  bool _busy = false;
  bool _started = false;
  bool _disposed = false;
  String? _price;
  StoreProduct? _product;
  Future<void>? _loadingProduct;
  StreamSubscription<List<StorePurchase>>? _subscription;
  Completer<PurchaseOutcome>? _waiting;

  @override
  bool get isPro => _pro;

  @override
  String? get price => _price;

  @override
  bool get busy => _busy;

  @override
  Future<void> start() async {
    if (_started) return;
    _started = true;
    _pro = await _local.isUnlocked();
    _subscription = _store.purchases.listen(_onPurchases, onError: (_) {});
    notifyListeners();
    // El precio se pide aparte: no debe retrasar el arranque ni fallar sin red.
    _loadingProduct = _loadProduct();
  }

  Future<void> _loadProduct() async {
    try {
      if (!await _store.isAvailable()) return;
      _product = await _store.product(kProProductId);
      _price = _product?.price;
      if (!_disposed) notifyListeners();
    } on Object {
      // Sin tienda o sin conexión: el precio queda desconocido.
    }
  }

  @override
  Future<PurchaseOutcome> purchase() async {
    if (_pro) return PurchaseOutcome.alreadyUnlocked;
    if (_waiting != null) return _waiting!.future;
    _setBusy(true);
    try {
      if (!_started) await start();
      if (!await _store.isAvailable()) return PurchaseOutcome.storeUnavailable;
      await _loadingProduct;
      if (_product == null) {
        await (_loadingProduct = _loadProduct());
      }
      final product = _product;
      if (product == null) return PurchaseOutcome.productNotFound;
      final waiting = _waiting = Completer<PurchaseOutcome>();
      final opened = await _store.buy(product);
      if (!opened) _finish(PurchaseOutcome.failed);
      return await waiting.future;
    } on Object {
      return PurchaseOutcome.failed;
    } finally {
      _waiting = null;
      _setBusy(false);
    }
  }

  @override
  Future<PurchaseOutcome> restore() async {
    if (_pro) return PurchaseOutcome.alreadyUnlocked;
    if (_waiting != null) return _waiting!.future;
    _setBusy(true);
    try {
      if (!_started) await start();
      if (!await _store.isAvailable()) return PurchaseOutcome.storeUnavailable;
      final waiting = _waiting = Completer<PurchaseOutcome>();
      await _store.restore();
      return await waiting.future.timeout(
        restoreTimeout,
        onTimeout: () => PurchaseOutcome.nothingToRestore,
      );
    } on Object {
      return PurchaseOutcome.failed;
    } finally {
      _waiting = null;
      _setBusy(false);
    }
  }

  Future<void> _onPurchases(List<StorePurchase> purchases) async {
    for (final purchase in purchases) {
      if (purchase.productId != kProProductId) continue;
      switch (purchase.state) {
        case StorePurchaseState.purchased:
        case StorePurchaseState.restored:
          await _unlock();
          try {
            await _store.complete(purchase);
          } on Object {
            // La tienda lo reenviará: ya quedó desbloqueado.
          }
          _finish(PurchaseOutcome.unlocked);
        case StorePurchaseState.pending:
          _finish(PurchaseOutcome.pending);
        case StorePurchaseState.canceled:
          _finish(PurchaseOutcome.cancelled);
        case StorePurchaseState.error:
          _finish(PurchaseOutcome.failed);
      }
    }
  }

  Future<void> _unlock() async {
    if (_pro) return;
    _pro = true;
    await _local.setUnlocked(true);
    if (!_disposed) notifyListeners();
  }

  void _finish(PurchaseOutcome outcome) {
    final waiting = _waiting;
    if (waiting != null && !waiting.isCompleted) waiting.complete(outcome);
  }

  void _setBusy(bool value) {
    if (_busy == value || _disposed) return;
    _busy = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
