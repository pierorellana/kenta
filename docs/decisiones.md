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
