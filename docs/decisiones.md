# Registro de decisiones

Cada decisión que no está en el plan o en el prototipo, y cada desviación del plan.
Formato: fecha · decisión · motivo.

## 2026-12-21 · Hito 0

| # | Decisión | Motivo |
| --- | --- | --- |
| 1 | `applicationId` / bundle id: `com.pierorellana.kenta`. | Confirmado por Piero. No se puede cambiar tras publicar. |
| 2 | **Sin datos de ejemplo.** Se elimina el campo `Group.isSample`, el grupo "Viaje a Montañita" y el enlace "Ver un ejemplo" de la Bienvenida. La Bienvenida solo ofrece "Crear mi primer grupo". | Instrucción de Piero: la app se desarrolla directamente para producción. Los datos del prototipo (Montañita, $252.00) se usan solo como caso de prueba automatizado, nunca como datos de la app. |
| 3 | **FVM** para fijar el SDK. Flutter **3.50.2** (versión pedida por Piero), declarada en `.fvmrc` y usada también por el CI. | Reproducibilidad entre máquinas y CI. El Flutter global (3.13.8) es demasiado viejo y no se toca. |
| 4 | Estructura: la raíz del repo es la carpeta `kenta_app`; el repo remoto es `pierorellana/kenta`. | El plan pide monorepo con `apps/` y `packages/`. |
| 5 | El prototipo (HTML, capturas, fuentes `.dc.html`) y los logos se copian a `docs/diseno/`; el plan a `docs/plan/`. Sin modificarlos. | Que el diseño no se pierda. |
| 6 | Se ignoran `*.zip` y los archivos generados (`*.g.dart`, etc.). | El CI los genera. |
| 7 | El PDF del plan suelto difiere en bytes del PDF del zip; se asume el mismo contenido (el `.md` coincide con el brief). Ambos están en `docs/plan/` (el `.md` y el PDF original). | No se pudo extraer texto del PDF en esta máquina. |
| 8 | Melos **8.11.1**: la configuración y los scripts viven en el `pubspec.yaml` de la raíz (workspace de pub), no en `melos.yaml`. | Melos 7+ eliminó `melos.yaml` en favor de los workspaces nativos de Dart. Los scripts pedidos existen: `bootstrap` (comando propio de Melos), `analyze`, `format`, `test`, `gen`; más `format:check` para el CI. |
| 9 | Dart 3.14.2 / Flutter 3.50.2. Cada paquete usa `resolution: workspace` y `sdk: ^3.14.2`. Un solo `pubspec.lock` en la raíz. | Es lo que trae la versión de Flutter fijada. |
| 10 | **No se usa Material ni Cupertino.** La app arranca con `WidgetsApp` (`package:flutter/widgets.dart`). Se quitaron `material_ui` y `cupertino_icons` del `pubspec`. | En Flutter 3.50 ambas librerías salieron del SDK (`material_ui`, `cupertino_ui`) y `flutter/cupertino.dart` está deprecado. El brief ya pedía componentes propios con apariencia iOS, así que son dependencias innecesarias. |
| 11 | Los paquetes y la app tienen `publish_to: none`, sin LICENSE ni CHANGELOG. | Proyecto privado, no se publica en pub.dev. |
| 12 | Análisis estricto: `strict-casts`, `strict-inference`, `strict-raw-types` y `--fatal-infos`, sobre `flutter_lints`. | "Cero advertencias" del brief. |
| 13 | El CI instala Flutter 3.50.2 con `subosito/flutter-action` y Melos 8.11.1 fijo. | Mismo SDK en local y en CI. |

## Decisiones tomadas de antemano (del brief, para no olvidarlas)

- Los grupos archivados **no** cuentan para el límite gratis de 2 grupos.
- Paywall: subtítulo contextual según el origen (límite de grupos vs. función Pro vs. enlace "N de 2 gratis").
- El Paywall muestra 3 beneficios (los del plan), no los 4 del prototipo.

## 2026-12-22 · Hito 1 (`split_engine`)

| # | Decisión | Motivo |
| --- | --- | --- |
| 14 | **Corrección de signos en la fórmula del saldo.** El plan escribe `saldo = pagado − parte + recibido − enviado`. Implementado: `saldo = pagado − parte + enviado − recibido`. | Con la fórmula literal, si A debe 10 a B (saldo −10) y le paga 10, el saldo de A baja a −20 en lugar de subir a 0: registrar un pago aumentaría la deuda. Con el signo corregido, quien envía dinero se acerca a 0 desde abajo y quien lo recibe, desde arriba. La suma sigue siendo 0. Hay un test (y una mutación probada) que lo cubre. **Avisado a Piero.** |
| 15 | Porcentaje guardado en **puntos base** (1/100 de %): 33.33% = `3333`, 100% = `10000`. `weight` de `ExpenseShare` usa esa unidad en `percent` y el número de partes en `shares`; en `equal` vale 1; en `exact`, el monto tecleado en la moneda del gasto. | Enteros, sin `double`. Permite 33.33 / 33.33 / 33.34 exactos. |
| 16 | Tasa de cambio como entero escalado por 1,000,000 (`kRateScale`): 1.0850 = `1085000`. Significa "unidades de moneda base por 1 unidad de la moneda del gasto". Redondeo half-up **una sola vez** sobre el valor exacto (con `BigInt` para que no desborde). | Regla del dinero del brief. |
| 17 | Columnas derivadas por gasto: `amountBaseMinor` (monto convertido) y por pagador `paidBaseMinor`. Los pagos de cada pagador se convierten repartiendo `amountBaseMinor` por mayor resto, en proporción a lo que pagó. | Mantiene que la suma de pagos en base = monto en base, sin errores de redondeo por pagador. |
| 18 | División **exacta** en otra moneda: lo tecleado suma `amountMinor` (moneda del gasto) y la parte en base se obtiene repartiendo `amountBaseMinor` en proporción a lo tecleado (mayor resto). En la misma moneda el resultado es exactamente lo tecleado. | Convertir cada parte por separado rompería la invariante 2. |
| 19 | El motor devuelve `Outcome<T>` (`Valid` / `Invalid(reason, remaining)`) para lo que el usuario puede teclear, en vez de lanzar excepciones. `remaining` = objetivo − suma (positivo = falta, negativo = sobra) para mostrar "Faltan $X" en vivo. Solo se lanza `ArgumentError`/`InvariantViolation` ante errores de programación o datos corruptos. | Validación en vivo del selector de división. |
| 20 | El orden de las listas que recibe el motor **es** el orden del grupo (desempata el mayor resto y la liquidación). Quien llama (repositorio) debe ordenar a los miembros por su posición en el grupo. `settle` acepta además `memberOrder` explícito. | Resultado siempre idéntico. |
| 21 | La tabla de monedas (`Currency`, `kCurrencies`: 20 monedas, decimales según ISO 4217) y `MoneyFormatter` viven en `split_engine`, no en `core_ui`. Formato: `$1,234.56`, `−$13.75` (menos tipográfico, como el prototipo), separadores configurables en un solo lugar. | Son Dart puro y los necesitan el motor y el almacenamiento; así `core_storage` no depende de la UI. |
| 22 | No hay análisis (parseo) de montos tecleados ni de tasas en este hito. | Se hará junto con la UI (Hitos 4 y 5), donde se decide el teclado. |
| 23 | Un gasto cuyo monto convertido a la moneda base redondea a 0 es inválido (`invalidAmount`). | Evita gastos de 0 en la base. |
