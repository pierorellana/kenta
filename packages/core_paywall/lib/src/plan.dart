import 'package:flutter/foundation.dart';

/// Días de prueba con todo desbloqueado. Cuentan desde que se guarda el primer
/// gasto (no desde que se instala la app).
const int kTrialDays = 30;

/// Producto no consumible de la compra única (mismo id en ambas tiendas).
const String kProProductId = 'pro_unlock';

/// Lo que solo se puede usar con acceso (prueba vigente o compra).
///
/// Ver, compartir en texto o imagen, **exportar y restaurar los datos** nunca
/// están aquí: los datos son del usuario, incluso con la prueba terminada.
enum ProFeature {
  /// Crear un grupo nuevo.
  newGroup,

  /// Resumen en PDF.
  pdfSummary,

  /// Gastos en otra moneda con tasa de cambio fijada por el usuario.
  multiCurrency,

  /// Foto del recibo guardada en el teléfono.
  receiptPhotos,

  /// Resumen de texto e imagen sin la línea "Hecho con Kenta". Solo con la
  /// compra: durante la prueba los resúmenes llevan la marca.
  noWatermark,
}

/// En qué punto está el acceso a Kenta.
enum AccessLevel {
  /// Dentro de la prueba (o sin empezarla: aún no hay ningún gasto).
  trial,

  /// La prueba terminó y no hay compra: solo lectura.
  expired,

  /// Compra única hecha: todo, para siempre.
  purchased,
}

/// Qué puede hacer la persona ahora mismo. Se calcula con [AccessRules].
@immutable
class Access {
  const Access._(this.level, this.daysLeft, this.trialStarted);

  /// Compra hecha.
  static const Access purchased = Access._(AccessLevel.purchased, 0, true);

  final AccessLevel level;

  /// Días que quedan de prueba (1…[kTrialDays]); 0 si no aplica.
  final int daysLeft;

  /// Si ya se guardó algún gasto (y por tanto la prueba corre).
  final bool trialStarted;

  /// Crear y cambiar cosas. Con la prueba terminada solo se lee.
  bool get canEdit => level != AccessLevel.expired;

  /// Si [feature] se puede usar ahora.
  bool allows(ProFeature feature) => switch (level) {
    AccessLevel.purchased => true,
    AccessLevel.expired => false,
    AccessLevel.trial => feature != ProFeature.noWatermark,
  };

  @override
  bool operator ==(Object other) =>
      other is Access &&
      other.level == level &&
      other.daysLeft == daysLeft &&
      other.trialStarted == trialStarted;

  @override
  int get hashCode => Object.hash(level, daysLeft, trialStarted);

  @override
  String toString() => 'Access($level, daysLeft: $daysLeft)';
}

/// Reglas de la prueba y la compra. Funciones puras: se prueban sin tienda
/// ni reloj.
abstract final class AccessRules {
  /// [trialStart] es la huella más antigua de uso (primer gasto); null si
  /// todavía no hay ninguno. [now] nunca debe ir hacia atrás (ver el
  /// controlador de la app).
  static Access resolve({
    required bool purchased,
    required DateTime? trialStart,
    required DateTime now,
  }) {
    if (purchased) return Access.purchased;
    if (trialStart == null) {
      return const Access._(AccessLevel.trial, kTrialDays, false);
    }
    // Una fecha de inicio futura (reloj raro) no regala tiempo.
    final start = trialStart.isAfter(now) ? now : trialStart;
    final end = start.add(const Duration(days: kTrialDays));
    if (!now.isBefore(end)) {
      return const Access._(AccessLevel.expired, 0, true);
    }
    final hours = end.difference(now).inHours;
    final days = ((hours + 23) ~/ 24).clamp(1, kTrialDays);
    return Access._(AccessLevel.trial, days, true);
  }
}
