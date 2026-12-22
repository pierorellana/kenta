/// Cuántos grupos activos son gratis. Los archivados no cuentan.
const int kFreeGroupLimit = 2;

/// Producto no consumible de la compra única (mismo id en ambas tiendas).
const String kProProductId = 'pro_unlock';

/// Lo que solo incluye Pro. Todo lo demás es gratis para siempre.
///
/// Las formas de dividir, gastos y participantes ilimitados, el resumen en
/// texto e imagen y **exportar o restaurar los datos** nunca están aquí: los
/// datos son del usuario.
enum ProFeature {
  /// Crear el 3.er grupo activo en adelante.
  unlimitedGroups,

  /// Resumen en PDF.
  pdfSummary,

  /// Gastos en otra moneda con tasa de cambio fijada por el usuario.
  multiCurrency,

  /// Foto del recibo guardada en el teléfono.
  receiptPhotos,

  /// Resumen de texto e imagen sin la línea "Hecho con Kenta".
  noWatermark,
}

/// Reglas del plan gratis. Funciones puras: se prueban sin tienda.
abstract final class FreePlan {
  /// Crear un grupo nuevo. **Un grupo ya creado nunca se bloquea**: esta
  /// regla solo decide si se puede crear otro.
  static bool canCreateGroup({
    required int countedGroups,
    required bool isPro,
  }) => isPro || countedGroups < kFreeGroupLimit;

  /// Cuántos grupos gratis quedan (nunca negativo).
  static int freeGroupsLeft(int countedGroups) =>
      countedGroups >= kFreeGroupLimit ? 0 : kFreeGroupLimit - countedGroups;

  /// Si [feature] se puede usar sin pagar. Hoy ninguna función Pro es
  /// gratis; el método existe para que la pantalla no repita la regla.
  static bool isFree(ProFeature feature) => false;

  /// Si [feature] se puede usar con ese estado de compra.
  static bool allows(ProFeature feature, {required bool isPro}) =>
      isPro || isFree(feature);
}
