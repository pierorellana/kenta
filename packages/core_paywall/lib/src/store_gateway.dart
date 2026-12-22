import 'package:in_app_purchase/in_app_purchase.dart';

import 'plan.dart';

/// Estado de una compra tal como la cuenta la tienda.
enum StorePurchaseState { pending, purchased, restored, canceled, error }

/// Una compra que la tienda reporta (de las que nos interesan).
class StorePurchase {
  const StorePurchase({
    required this.productId,
    required this.state,
    this.message,
    this.raw,
  });

  final String productId;
  final StorePurchaseState state;
  final String? message;

  /// El objeto original de la tienda, para confirmarlo con [StoreGateway.complete].
  final Object? raw;
}

/// Lo mínimo que se necesita de la tienda. Existe para poder probar
/// [StoreEntitlementService] sin App Store ni Google Play.
abstract interface class StoreGateway {
  /// Compras que llegan en cualquier momento (también al abrir la app).
  Stream<List<StorePurchase>> get purchases;

  Future<bool> isAvailable();

  /// Precio ya formateado de [productId], o `null` si la tienda no lo conoce.
  Future<StoreProduct?> product(String productId);

  /// Abre la hoja de pago. `false` si no se pudo abrir.
  Future<bool> buy(StoreProduct product);

  Future<void> restore();

  Future<void> complete(StorePurchase purchase);
}

class StoreProduct {
  const StoreProduct({required this.id, required this.price, this.raw});

  final String id;
  final String price;
  final Object? raw;
}

/// La tienda real, vía `in_app_purchase` (App Store y Google Play).
class InAppPurchaseGateway implements StoreGateway {
  InAppPurchaseGateway([InAppPurchase? iap])
    : _iap = iap ?? InAppPurchase.instance;

  final InAppPurchase _iap;

  @override
  Stream<List<StorePurchase>> get purchases => _iap.purchaseStream.map(
    (list) => [
      for (final purchase in list)
        if (purchase.productID == kProProductId) _convert(purchase),
    ],
  );

  static StorePurchase _convert(PurchaseDetails purchase) => StorePurchase(
    productId: purchase.productID,
    state: switch (purchase.status) {
      PurchaseStatus.pending => StorePurchaseState.pending,
      PurchaseStatus.purchased => StorePurchaseState.purchased,
      PurchaseStatus.restored => StorePurchaseState.restored,
      PurchaseStatus.canceled => StorePurchaseState.canceled,
      PurchaseStatus.error => StorePurchaseState.error,
    },
    message: purchase.error?.message,
    raw: purchase,
  );

  @override
  Future<bool> isAvailable() => _iap.isAvailable();

  @override
  Future<StoreProduct?> product(String productId) async {
    final response = await _iap.queryProductDetails({productId});
    if (response.productDetails.isEmpty) return null;
    final details = response.productDetails.first;
    return StoreProduct(id: details.id, price: details.price, raw: details);
  }

  @override
  Future<bool> buy(StoreProduct product) => _iap.buyNonConsumable(
    purchaseParam: PurchaseParam(
      productDetails: product.raw! as ProductDetails,
    ),
  );

  @override
  Future<void> restore() => _iap.restorePurchases();

  @override
  Future<void> complete(StorePurchase purchase) async {
    final raw = purchase.raw;
    if (raw is PurchaseDetails && raw.pendingCompletePurchase) {
      await _iap.completePurchase(raw);
    }
  }
}
