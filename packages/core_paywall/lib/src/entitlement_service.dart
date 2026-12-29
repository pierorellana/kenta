import 'package:flutter/foundation.dart';

import 'plan.dart';

/// Resultado de comprar o restaurar.
enum PurchaseOutcome {
  /// Se desbloqueó Pro ahora.
  unlocked,

  /// Ya estaba desbloqueado.
  alreadyUnlocked,

  /// La persona cerró la hoja de pago.
  cancelled,

  /// La tienda dejó la compra pendiente (p. ej. aprobación familiar).
  pending,

  /// No hay tienda (sin Google Play / App Store, o sin conexión).
  storeUnavailable,

  /// La tienda no conoce `pro_unlock` (producto aún sin publicar).
  productNotFound,

  /// "Restaurar compra" no encontró ninguna compra.
  nothingToRestore,

  /// Cualquier otro error de la tienda.
  failed,
}

/// Estado de la compra única. Las pantallas lo escuchan (es un
/// [Listenable]) y nunca hablan con la tienda directamente.
///
/// Hay tres implementaciones: [StoreEntitlementService] (la real),
/// [FakeEntitlementService] (tests y desarrollo) y
/// [UnlockedEntitlementService] (todo Pro, solo con una bandera de
/// compilación para capturas y demostraciones).
abstract class EntitlementService extends ChangeNotifier {
  /// Si la compra única está hecha. Con la copia local es válido sin internet.
  bool get isPro;

  Access _trial = AccessRules.resolve(
    purchased: false,
    trialStart: null,
    now: DateTime.now(),
  );

  /// Qué se puede hacer ahora: compra, prueba vigente o prueba terminada.
  Access get access => isPro ? Access.purchased : _trial;

  /// Fija el estado de la prueba. [start] es el primer gasto guardado (null si
  /// no hay) y [now] la hora que la app da por buena (nunca va hacia atrás).
  void setTrial({required DateTime? start, required DateTime now}) {
    final next = AccessRules.resolve(
      purchased: false,
      trialStart: start,
      now: now,
    );
    if (next == _trial) return;
    _trial = next;
    notifyListeners();
  }

  /// Precio tal como lo devuelve la tienda ("$3.99", "3,99 €"). `null` si
  /// aún no se sabe: nunca se inventa un precio.
  String? get price;

  /// Hay una compra o restauración en curso.
  bool get busy;

  /// Lee el estado guardado y se conecta con la tienda. Es seguro llamarlo
  /// más de una vez.
  Future<void> start();

  /// Abre la hoja de pago de la tienda.
  Future<PurchaseOutcome> purchase();

  /// Pide a la tienda las compras anteriores (cambio de teléfono).
  Future<PurchaseOutcome> restore();
}

/// Copia local del desbloqueo, para que la app funcione sin internet. La
/// tienda sigue siendo la fuente de verdad: esto solo la recuerda.
abstract interface class EntitlementStore {
  Future<bool> isUnlocked();

  Future<void> setUnlocked(bool unlocked);
}

/// Todo desbloqueado, sin tienda. Solo se elige con una bandera de
/// compilación (`--dart-define=KENTA_PRO=true`); nunca es el valor por defecto.
class UnlockedEntitlementService extends EntitlementService {
  @override
  bool get isPro => true;

  @override
  String? get price => null;

  @override
  bool get busy => false;

  @override
  Future<void> start() async {}

  @override
  Future<PurchaseOutcome> purchase() async => PurchaseOutcome.alreadyUnlocked;

  @override
  Future<PurchaseOutcome> restore() async => PurchaseOutcome.alreadyUnlocked;
}
