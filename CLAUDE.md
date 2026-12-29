# Kenta · guía para trabajar en este repo

App móvil (iOS y Android) para dividir gastos. **Sin cuenta, sin internet, sin servidor.**
Todos los datos viven en el teléfono. Modelo: prueba de 30 días con todo desbloqueado (empieza al guardar el primer gasto) + compra única `pro_unlock` (USD 3.99); sin compra, después de la prueba queda en solo lectura.

Fuentes de verdad: `docs/plan/` (qué hace) y el código de `core_ui` (cómo se ve; `docs/diseno/` es el diseño inicial, solo histórico). Decisiones y desviaciones, que mandan sobre el plan: `docs/decisiones.md` (las marcadas «Sustituida» ya no valen).
Idioma: documentación y respuestas en **español**; código (clases, variables, commits) en **inglés**; textos de UI en ARB (`es` y `en`).

## Estructura (monorepo, workspace de pub + Melos)

- `apps/kenta`: la app. `packages/split_engine` (Dart puro), `core_ui`, `core_paywall`, `core_storage`, `core_l10n`.
- Flutter fijado con **FVM** en `.fvmrc` (3.50.2). Siempre `fvm flutter` / `fvm dart`, o el PATH de `.fvm/flutter_sdk/bin`.
- Config de Melos en el `pubspec.yaml` de la raíz (Melos 8 ya no usa `melos.yaml`).

## Comandos

```
melos bootstrap          # pub get del workspace
melos run gen            # build_runner + gen-l10n (los *.g.dart NO se suben)
melos run format         # dart format  (format:check solo verifica)
melos run analyze        # cero advertencias, incluidos infos
melos run test           # tests de todos los paquetes
cd apps/kenta && fvm flutter test integration_test -d <simulador>   # flujos completos con la app real (SQLite en archivo, fuentes reales)
cd apps/kenta && fvm flutter run --release -d <id>
```

## Reglas del dinero (innegociables)

- Todo el dinero es **entero en la unidad menor**. Nunca `double`. Cada moneda tiene sus decimales (USD/EUR 2, JPY 0…).
- Ids: **UUID v4**. Formato de montos solo en `MoneyFormatter`.
- Invariantes (con tests): suma de `paidMinor` = monto; suma de `shareMinor` = monto en moneda base; suma de saldos de un grupo = 0; ningún campo de dinero es float.
- Multimoneda: tasa del usuario guardada como entero escalado (millonésimas); se redondea **una sola vez**.
- Reparto: método del mayor resto; el empate lo gana quien aparece primero en el grupo (resultado determinista).

## Datos (`core_storage`)

- Drift sobre SQLite, Dart puro. Todo pasa por `KentaStorage` (repositorios): la UI nunca toca tablas.
- Borrado lógico (`deletedAt` + `updatedAt`). Lo que se puede editar/borrar tiene `updatedAt` (la restauración fusiona por UUID y gana el más reciente).
- Miembros siempre en orden del grupo (`position`, luego `id`): desempata reparto y liquidación.
- Rutas de fotos **relativas** (`receipts/<id>.<ext>`). Respaldo `.kenta` = zip con `datos.json` + `recibos/`; se valida como entrada no confiable.
- Cambiar una tabla = subir `schemaVersion`, `melos run schema:dump`, paso en `onUpgrade` y test de migración.
- Tras `melos bootstrap` correr `melos run gen` (genera `*.g.dart` y `test/generated_migrations/`, ninguno se versiona).

## UI (`core_ui`, `core_l10n`)

- Todo componente visual sale de `core_ui` (tokens, `KentaTheme`, animaciones, widgets). Las pantallas no inventan colores ni tamaños.
- Galería de componentes: solo con `--dart-define=KENTA_GALLERY=true` (en debug o release). Cualquier componente nuevo se añade a la galería y a sus tests.
- Navegación con `Navigator` y rutas de `core_ui`; sin Riverpod ni go_router (dependen de Material). Datos: `KentaScope` + `StreamBuilder` sobre los `watch*` (streams de una sola escucha: no desmontar el `StreamBuilder`). Ver `docs/decisiones.md` #51–#53.
- Para ver las pantallas reales con las fuentes reales (Roboto y Noto Serif) sin teléfono: `KENTA_SHOTS=carpeta fvm flutter test tool/render_screens.dart` (en `apps/kenta`); `tool/preview_icons.dart` dibuja todos los iconos.
- Textos: ARB en `core_l10n/lib/l10n` (`app_es.arb` es la plantilla). Cambiar un texto = `melos run gen`. Los `*/generated/` no se suben.
- Animaciones de entrada: solo con `ScreenEntrance`/`FlipIn`/`RiseIn`/`PopIn`; nunca al reconstruir; con "reducir movimiento" se muestra el estado final.

## Negocio

- `kTrialDays = 30`; no hay límite de grupos. **Los datos nunca se bloquean:** pasada la prueba sin compra, todo se ve, se comparte el resumen y se exporta el respaldo; no se crea ni edita nada. El Paywall solo cuando la prueba terminó o para quitar la marca (`ProFeature.noWatermark`, solo con compra). El inicio de la prueba lo calcula `TrialController` (el más antiguo entre ajustes, Keychain de iOS y gasto más antiguo; reloj que no retrocede). Ver `docs/decisiones.md` #125–#128.
- El acceso se consulta solo vía `context.entitlement` (`EntitlementService.access`, `isPro`); lo que exige acceso pasa por `ensurePro(context, ProFeature)`. Demos sin tienda: `--dart-define=KENTA_PRO=true`. Servicios del sistema (compartir, archivos, cámara) por `KentaServices` (`context.services`), con dobles en `test/harness.dart`. Ver `docs/decisiones.md` #69–#81.
- Precio siempre el que devuelve la tienda. Sin anuncios, analítica, Firebase ni SDK con red. Sin permiso de internet innecesario.

## Diseño

- **Zona del pulgar:** acciones y salidas (guardar, cancelar, listo, añadir, navegación del grupo) van abajo (`KentaBottomBar`, `BottomActions`); arriba solo título. Ver `docs/decisiones.md` #114–#119.
- Estilo iOS con componentes propios (`core_ui`), no Material. En Flutter 3.50 Material y Cupertino ya no vienen en el SDK: no los añadas; la base es `WidgetsApp`.
- **Nada de sombra en títulos ni montos.** Solo tarjetas y botones llevan sombra.
- Respetar "reducir movimiento" (`MediaQuery.disableAnimations`). Animaciones solo en la entrada, nunca al reconstruir.
- Accesibilidad: etiquetas semánticas, áreas táctiles ≥ 44 px, contraste ≥ 4.5:1, texto hasta 130%.
- Todos los textos en ARB desde el primer día.

## Convenciones

- Commits pequeños, en inglés, Conventional Commits (`feat:`, `fix:`, `test:`, `chore:`, `docs:`). Etiqueta `hito-N` al cerrar cada hito.
- Nunca `--force`. Nunca subir `*.jks`, `*.keystore`, `key.properties`, Firebase, certificados ni secretos.
- Pocas dependencias, cada una justificada. Verifica versiones en pub.dev.
- Tests en verde, `analyze` sin advertencias y `format` aplicado antes de cada commit. No des algo por terminado sin ejecutarlo.
