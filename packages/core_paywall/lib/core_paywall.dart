/// Compra única, límites gratis y restaurar compra.
///
/// Sin red propia: la tienda (App Store / Google Play) es la única fuente de
/// verdad de la compra. Aquí solo se decide qué es gratis, qué es Pro y se
/// habla con la tienda a través de [EntitlementService].
library;

export 'src/entitlement_service.dart';
export 'src/fake_entitlement_service.dart';
export 'src/plan.dart';
export 'src/store_entitlement_service.dart';
export 'src/store_gateway.dart';
