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

## 2026-12-22 · Hito 2 (`core_storage`)

| # | Decisión | Motivo |
| --- | --- | --- |
| 24 | `core_storage` es **Dart puro** (sin Flutter): Drift 2.36 + `sqlite3` 3.9 (SQLite empaquetado por *build hooks*, sin `sqlite3_flutter_libs`). La app solo le pasa el archivo (`openKentaDatabaseFile`) y la carpeta de documentos (`path_provider`). | Se prueba con `dart test` y base en memoria, sin emulador. |
| 25 | Esquema: las 7 entidades del plan + tabla `settings` (clave/valor para idioma, tema, moneda por defecto, bienvenida vista, último respaldo). Se eligió la tabla de Drift en vez de `shared_preferences`. | Una dependencia menos y las preferencias quedan en un solo sitio. |
| 26 | Se **añaden campos al modelo del plan** para poder fusionar respaldos y ordenar de forma determinista: `Group.updatedAt` y `Group.deletedAt`; `Member.position` (orden en el grupo, desempata el reparto y la liquidación) y `Member.updatedAt`; `Settlement.createdAt`, `updatedAt` y `deletedAt`; `Expense.createdAt`; `Expense.amountBaseMinor`, `ExpensePayer.paidBaseMinor` (derivadas, ver #17). Se quitó `Group.isSample` (ver #2). | La regla "gana el `updatedAt` más reciente y se respeta `deletedAt`" exige esos campos en todo lo que se puede editar o borrar. |
| 27 | **Borrado lógico** de gastos, grupos y pagos (`deletedAt` + `updatedAt`). "Desmarcar un pago" también es borrado lógico. Los miembros **no** se borran si tienen historial (`MemberInUseException`); solo se borran los que nadie usa. | Que un respaldo restaurado no resucite lo borrado. |
| 28 | Fechas guardadas como **texto ISO-8601 UTC** (`store_date_time_values_as_text`). | Precisión de milisegundos para comparar `updatedAt` y legibilidad. |
| 29 | `receiptPath` es una ruta **relativa** (`receipts/<idGasto>.<ext>`) a la carpeta de documentos. | En iOS la ruta absoluta del contenedor cambia entre actualizaciones. Las fotos de gastos borrados lógicamente se conservan (no hay limpieza automática en el MVP). |
| 30 | `Tú` se identifica con `Member.isMe` (uno por grupo, por código y verificado en el respaldo). Un índice único parcial no se usó para mantener el esquema 100% declarativo en Drift. | Simplicidad. |
| 31 | **Respaldo `.kenta`**: zip con `datos.json` (`app: kenta`, `schemaVersion`, grupos, miembros, gastos con pagadores y partes, pagos) y `recibos/`. Incluye registros borrados. **No** incluye `entitlements` ni `settings`. | La compra se confirma con la tienda; las preferencias son del dispositivo. |
| 32 | **Restauración** (todo o nada, en una transacción): por UUID, gana el `updatedAt` más reciente; en empate exacto gana el borrado; un gasto ganador reemplaza también sus pagadores, partes y foto. Se conserva el `isMe` local de miembros ya existentes; un miembro nuevo solo será `isMe` si el grupo no tiene uno. Un grupo con otra moneda base en el respaldo se rechaza. | Pedido en el brief; la misma lógica servirá para la v1.5 (QR). |
| 33 | **Validación estricta del archivo antes de tocar la base**: JSON bien tipado, dinero solo con enteros, UUID v4, referencias dentro del mismo grupo, invariantes 1 y 2 en cada gasto, `receiptPath` solo `receipts/<archivo>` (sin `..`, `/` ni subcarpetas), `schemaVersion` no mayor al soportado, límites de tamaño. Las entradas del zip se leen por nombre conocido: un nombre hostil no escribe fuera de la carpeta. | El archivo viene de fuera: es entrada no confiable. |
| 34 | Migraciones: `schemaVersion = 1`, volcado en `drift_schemas/drift_schema_v1.json` (se versiona). `melos run gen` genera los ayudantes de prueba (`test/generated_migrations/`, no se versionan) y un test verifica que el esquema real coincide con el volcado. Al subir de versión: `melos run schema:dump`, nuevo paso en `onUpgrade` y test de migración. | "Migraciones desde la v1". |
| 35 | `ExpenseRepository.save` **vuelve a comprobar las invariantes** antes de escribir y lanza `InvariantViolation`; la base tiene además `CHECK` (montos > 0, partes ≥ 0, emisor ≠ receptor) y claves foráneas activas. | Defensa en profundidad: un error de UI no puede guardar números inconsistentes. |
| 36 | El límite gratis **no** se aplica en `createGroup`: el repositorio solo ofrece `countTowardFreeLimit()` (activos = ni archivados ni borrados). La regla vive en `core_paywall` (Hito 5). | Una sola fuente de la regla de negocio. |
| 37 | UUID v4 con generador propio (`Random.secure`, 15 líneas, con test) en lugar del paquete `uuid`. Reloj (`Clock`) e ids inyectables. | Menos dependencias; tests deterministas. |
| 38 | El nombre de "Tú" se guarda tal como lo pasa la UI (`Tú` / `You`, según idioma al crear el grupo). | El texto de UI vive en ARB; el almacenamiento no traduce. |

## 2026-12-22 · Hito 3 (`core_ui` y `core_l10n`)

| # | Decisión | Motivo |
| --- | --- | --- |
| 39 | **Paleta clara = prototipo, exacta** (test que compara cada hex). **Paleta oscura derivada**: fondo `#0D1511`, tarjeta `#17231D`, borde `#25362D`, texto `#F1F4F1`, secundario `#A3AFA8`, acento de enlaces `#9CC7AC` (el verde musgo solo no se lee sobre oscuro), positivo `#5FC28D`, negativo `#FF8F78`, menta `#22342A`/`#CFE3D6`, degradado `#1A2D23 → #122119 → #0D1511`. El botón principal conserva el musgo `#40584A`. | El prototipo solo trae modo claro. Un test calcula el contraste WCAG de 26 pares texto/fondo en **ambas** paletas: todos ≥ 4.5:1. |
| 40 | **Inter** (OFL, v4.1) se empaqueta en `core_ui/assets/fonts` (Regular, Medium, SemiBold, Bold + licencia). iOS usa la fuente del sistema (SF); Android y el resto, Inter. | La app no tiene internet: no se descarga ninguna fuente. |
| 41 | Dependencia nueva: **`path_drawing`** (solo en `core_ui`). Dibuja los iconos con los mismos trazos SVG del prototipo (`KentaIcon`), idénticos en iOS y Android. | Evita redibujar a mano cada icono y evita depender de un paquete de iconos. |
| 42 | **Sin tests de imágenes (golden)**. En su lugar: tests de valores exactos (colores, tamaños, tipografía), semántica, áreas táctiles ≥ 44 px, animaciones y la galería sin desbordes (claro/oscuro, 100 % y 130 %, 390×844 y 320×568). La comparación visual con las capturas se hizo en simulador. | Los goldens cambian entre plataformas y versiones de fuente y dan falsos fallos en el CI. |
| 43 | **Animaciones**: solo se ejecutan una vez al aparecer el widget (controlador en el `State`; reconstruir el padre no las repite). Con "reducir movimiento" (`MediaQuery.disableAnimations`) no se crea controlador: el estado final se muestra de inmediato, y el logo y el brillo no se mueven. Hay tests para cada caso, con una mutación probada. | Regla de diseño del brief. |
| 44 | `KentaScaffold` anima la **entrada de la pantalla** (`ScreenEntrance`) pero no las transiciones entre rutas; eso lo decide el router en el Hito 4. La barra inferior (botón principal) flota sobre el contenido con un desvanecido: la lista se desliza por debajo, sin borde duro. | El desvanecido evita cortar filas justo encima del botón. |
| 45 | **Galería de componentes** (`ComponentGalleryScreen`): todos los componentes y copias estáticas de Bienvenida, Grupos, Gastos y Saldos con **datos de relleno solo de la galería**. Se muestra en debug o con `--dart-define=KENTA_GALLERY=true`; en release sin la bandera se elimina al compilar. Controles: tema, texto hasta 130 %, reducir movimiento y repetir animaciones. En desarrollo, `kenta_gallery.json` (carpeta temporal) permite abrirla en una página concreta para capturas (iOS no pasa variables de entorno a Dart). | "La galería se ve igual al prototipo". No contradice la decisión #2: la app real no trae datos de ejemplo. |
| 46 | `core_ui` depende de `core_l10n` **solo** para que la galería use los textos reales del ARB. Los rótulos propios de la galería (nombres de secciones y controles) están en español fijo: es una herramienta de desarrollo y no se incluye en el producto. | Textos de la app siempre en ARB. |
| 47 | `core_l10n`: ARB `es` (plantilla) y `en`, clase `KentaStrings`, código generado en `lib/l10n/generated` (no se versiona). Paywall con **3 beneficios honestos** (grupos ilimitados; resumen en PDF sin marca de agua; varias monedas y fotos de recibos) en lugar de los 4 del prototipo ("Es tuyo para siempre" no es un beneficio). Fechas y montos no van en ARB: los dan `intl`/`MoneyFormatter`. Tests: mismas claves, sin vacíos, mismos marcadores y plurales. | Brief: paywall honesto. |
| 48 | Pendiente para el Hito 4 (a propósito): campos de texto, selector de icono de grupo, categorías, nombres de los métodos de división y diálogos. Se añaden al ARB y a `core_ui` cuando exista la pantalla que los usa. | Evita componentes sin uso real. |
| 49 | Al probar la galería con 320 px de ancho y 130 % de texto aparecieron desbordes reales (cabecera de sección, filas con importe + círculo). Se corrigieron en `SectionHeader` (la parte derecha toma su tamaño natural, máx. la mitad) y `ListRow`. | Texto hasta 130 % es un requisito. |
| 50 | Corregido el script `melos run gen`: el paso de `flutter gen-l10n` usaba `--dir-exists` sobre un archivo y no encontraba ningún paquete; ahora `--file-exists=l10n.yaml`. | Habría dejado `core_l10n` sin generar en una máquina limpia. |
