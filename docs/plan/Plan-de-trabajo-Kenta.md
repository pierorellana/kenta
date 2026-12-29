# App Gastos compartidos: plan de trabajo

Dec 19, 2026 · @Pierre

## Resumen y propuesta de valor

Una app para dividir los gastos de viajes, cenas y roommates que funciona sin cuenta, sin internet y sin suscripción: el usuario la prueba 30 días con todo desbloqueado y paga una sola vez para seguir usándola. Nombre elegido: **Kenta** (sin conflictos detectados en la verificación del 19 de diciembre de 2026).

**Usuario objetivo:** la persona que paga primero y lleva la cuenta del grupo. Los demás participantes no necesitan instalar nada.

**Promesa:** cuentas claras en 10 segundos, sin registrarse.

**Diferenciadores frente a las apps que dependen de cuenta y nube (Splitwise y similares):**

1. **Sin cuenta:** se crea un grupo en segundos, sin correo ni contraseña.
2. **Funciona sin internet:** los datos viven en el dispositivo, ideal para viajes.
3. **Participantes sin la app:** el resumen se comparte como imagen, PDF o texto por WhatsApp.
4. **Pago único, sin anuncios:** no hay cuota mensual.
5. **Liquidación práctica:** el cálculo reduce las transferencias y muestra el dato de pago de cada persona.

Antes de lanzar, revisa los planes vigentes de los competidores: sus límites y precios cambian.

## Alcance del MVP

La v1 cubre el ciclo completo de un evento: crear el grupo, registrar gastos, ver saldos, liquidar y compartir el resultado. Todo lo que exige servidor queda fuera.

**Incluye en la v1**

- Grupos o eventos con participantes (solo nombres), moneda base y archivo de grupos terminados.
- Registro de gasto: monto, descripción, fecha, categoría, nota y foto del recibo guardada en el dispositivo.
- Uno o varios pagadores por gasto.
- Cuatro formas de dividir: igual, montos exactos, porcentaje y por partes.
- Pantalla de saldos con el neto de cada persona.
- Liquidación con pocas transferencias y registro de pagos realizados.
- Dato de pago por persona (banco y número, o un alias en texto libre) que se incluye en el resumen.
- Resumen compartible como texto, imagen y PDF.
- Multimoneda manual: el usuario fija la tasa de cambio del evento.
- Español e inglés, modo oscuro, respaldo por exportación de archivo.
- Compra única con restauración de compra.

**Fuera de la v1**

- Sincronización en vivo entre teléfonos y cuentas de usuario.
- Lectura automática de recibos por OCR.
- Integración con bancos o billeteras.
- Gráficos y estadísticas avanzadas.

**Versión 1.5 (después del lanzamiento)**

- Colaboración sin servidor: un participante exporta el grupo por QR o archivo, otro lo importa y los registros se fusionan por UUID.

## Pantallas y flujos principales

La app tiene 10 pantallas. El flujo central es: Inicio, Grupo, Nuevo gasto, Saldos, Liquidar, Compartir.

| # | Pantalla | Qué hace |
| --- | --- | --- |
| 1 | Inicio | Lista de grupos activos y archivados, con el saldo resumido de cada uno |
| 2 | Crear grupo | Nombre, ícono, moneda base y participantes |
| 3 | Detalle del grupo | Tres pestañas: Gastos, Saldos y Liquidar |
| 4 | Nuevo gasto | Monto, descripción, pagador(es), fecha, categoría, foto y división |
| 5 | Selector de división | Igual, exacta, porcentaje o partes, con la suma validada en vivo |
| 6 | Saldos | Neto por persona: a quién le deben y quién debe |
| 7 | Liquidar | Transferencias sugeridas, botón “marcar como pagado” y dato de pago |
| 8 | Compartir resumen | Vista previa y envío como texto, imagen o PDF |
| 9 | Ajustes | Idioma, moneda por defecto, respaldo, restaurar compra y acerca de |
| 10 | Paywall | Beneficios del desbloqueo, precio y botón de restaurar compra |

**Reglas de experiencia**

- Un gasto se registra en 4 toques o menos en el caso más común (pagador y división igual ya preseleccionados).
- La suma de la división se valida antes de guardar y muestra cuánto falta.
- Borrar un gasto pide confirmación y se puede deshacer unos segundos.

## Modelo de datos

Todo el dinero se guarda como entero en la unidad menor (centavos), y cada registro tiene un UUID v4. Así el cálculo es exacto y la fusión de la v1.5 no necesita servidor.

| Entidad | Campos clave | Notas |
| --- | --- | --- |
| Group | id, name, icon, baseCurrency, createdAt, archivedAt | archivedAt marca los eventos terminados |
| Member | id, groupId, name, paymentInfo | paymentInfo es texto libre (banco y cuenta, o alias) |
| Expense | id, groupId, description, amountMinor, currency, rateToBase, date, category, note, receiptPath, updatedAt, deletedAt | deletedAt permite borrar sin perder el rastro (soft delete) |
| ExpensePayer | expenseId, memberId, paidMinor | Uno o varios pagadores por gasto |
| ExpenseShare | expenseId, memberId, shareMinor, splitType, weight | shareMinor ya calculado y guardado; weight guarda el porcentaje o las partes |
| Settlement | id, groupId, fromMemberId, toMemberId, amountMinor, date | Pagos reales entre participantes |
| Entitlement | productId, unlockedAt | Estado local del desbloqueo; se confirma con la tienda |

**Invariantes que la app debe cumplir siempre**

- La suma de paidMinor de un gasto es igual a su amountMinor.
- La suma de shareMinor de un gasto es igual a su amountMinor, en moneda base después de convertir.
- La suma de todos los saldos de un grupo es 0.
- Ningún campo de dinero usa decimales flotantes.

## Lógica de división y liquidación

El cálculo se hace en tres pasos: repartir cada gasto, sumar el saldo neto de cada persona y emparejar deudores con acreedores. Esta lógica va en un paquete de Dart puro, sin dependencias de Flutter, para probarla con tests unitarios.

**1. Repartir un gasto (método del mayor resto)**

- Calcula la parte exacta de cada persona según el tipo de división (igual, exacta, porcentaje o partes).
- Redondea cada parte hacia abajo a centavos enteros.
- Reparte los centavos sobrantes de uno en uno a quienes tengan mayor resto. Si hay empate, gana el participante que aparece primero en la lista del grupo, así el resultado siempre es el mismo.

**2. Saldo neto de cada persona**

```latex
saldo_i = pagado_i - parte_i + recibido_i - enviado_i
```

Pagado y parte vienen de los gastos. Recibido y enviado vienen de los pagos registrados. Un saldo positivo significa que le deben; uno negativo, que debe.

**3. Liquidación con pocas transferencias (algoritmo voraz)**

```dart
List<Transfer> settle(Map<MemberId, int> balances) {
  final creditors = balances.entries.where((e) => e.value > 0).toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  final debtors = balances.entries.where((e) => e.value < 0).toList()
    ..sort((a, b) => a.value.compareTo(b.value));
  final out = <Transfer>[];
  var i = 0, j = 0;
  var c = creditors.isEmpty ? 0 : creditors[0].value;
  var d = debtors.isEmpty ? 0 : -debtors[0].value;
  while (i < creditors.length && j < debtors.length) {
    final pay = c < d ? c : d;
    out.add(Transfer(debtors[j].key, creditors[i].key, pay));
    c -= pay; d -= pay;
    if (c == 0 && ++i < creditors.length) c = creditors[i].value;
    if (d == 0 && ++j < debtors.length) d = -debtors[j].value;
  }
  return out;
}
```

El voraz genera como máximo n - 1 transferencias para n personas con saldo. El mínimo absoluto es un problema difícil en general; para grupos de menos de 20 personas el voraz es suficiente.

**Multimoneda:** cada gasto se convierte a la moneda base con la tasa que el usuario fijó al registrarlo, y se redondea una sola vez. La tasa se guarda en el gasto.

**Casos de prueba obligatorios**

| Caso | Resultado esperado |
| --- | --- |
| USD 100.00 en partes iguales entre 3 | 33.34, 33.33, 33.33 (el centavo sobrante al primero) |
| USD 10.00 por partes 2:1:1 | 5.00, 2.50, 2.50 |
| USD 0.01 entre 3 | 0.01, 0.00, 0.00 |
| A pagó 60 y B pagó 40, total 100 dividido igual entre A, B y C | C paga 26.66 a A y 6.67 a B |
| A debe 10 a B, B debe 10 a C, C debe 10 a A | Ninguna transferencia |
| A pagó 100 para 4 personas en partes iguales | B, C y D pagan 25.00 a A (3 transferencias) |
| Cualquier grupo | La suma de saldos es exactamente 0 |

## Stack y arquitectura

Flutter con un monorepo: la app de gastos es la primera de la familia y comparte paquetes con las siguientes (suscripciones e inventario).

| Capa | Elección | Por qué |
| --- | --- | --- |
| UI y lógica | Flutter, Riverpod, go\_router | Un solo código para iOS y Android, estado simple de probar |
| Datos | Drift (SQLite) | Consultas tipadas, migraciones y todo local |
| Cálculo | Paquete Dart puro `split_engine` | Se prueba sin emulador y se reutiliza |
| Compartir | share\_plus, pdf, printing, captura de widget a imagen | Resumen en texto, imagen y PDF |
| Compras | in\_app\_purchase (o RevenueCat si prefieres delegar la validación) | Producto no consumible `pro_unlock` en ambas tiendas |
| Idiomas | Flutter l10n con archivos ARB | Español e inglés desde el día 1 |
| v1.5 | qr\_flutter, mobile\_scanner | Importar y exportar grupos por QR |

**Estructura del monorepo (con Melos)**

```
familia/
  apps/
    gastos_compartidos/
  packages/
    split_engine/      # reparto, saldos y liquidación (Dart puro)
    core_ui/           # tema, componentes, tipografía
    core_paywall/      # compra única, límites y restaurar compra
    core_storage/      # base de datos y respaldo
    core_l10n/         # textos compartidos
```

Lo nativo queda para después: un widget de pantalla de inicio con el saldo de un grupo (WidgetKit y Glance) puede ser una mejora posterior donde tu experiencia nativa suma.

## Prueba por uso, precio y paywall

> **Actualizado el 29 de diciembre de 2026 (decisión #125):** el modelo de «2 grupos gratis» se sustituyó por una prueba de 30 días. Lo anterior tenía demasiadas fugas (archivar libera cupo, un solo grupo gigante, reutilizar un grupo, restaurar un respaldo, reinstalar).

La prueba dura **30 días con todo desbloqueado** y empieza al guardar el primer gasto. Después, sin compra, la app queda en **solo lectura**; el pago único (producto `pro_unlock`) lo desbloquea para siempre.

| Función | Prueba (30 días) | Terminada, sin compra | Compra (pago único) |
| --- | --- | --- | --- |
| Crear grupos, gastos, pagos y personas | Ilimitados | Solo lectura | Ilimitados |
| Formas de dividir | Todas | — | Todas |
| Todas las monedas (150) | Sí | — | Sí |
| Fotos de recibos | Sí | — | Sí |
| Resumen en texto e imagen | Con la marca de la app | Con la marca | Sin marca |
| Resumen en PDF | Sí | No | Sí |
| Ver, compartir resumen, exportar y restaurar el respaldo | Sí | Sí | Sí |

**Regla de oro:** los datos nunca se bloquean. Con la prueba terminada se puede ver, compartir y exportar todo; lo único que pide pago es agregar o cambiar. El inicio de la prueba se calcula con el dato más antiguo (ajustes, Keychain de iOS, primer gasto) para que reinstalar o restaurar un respaldo no dé otro mes.

| Concepto | Valor |
| --- | --- |
| Precio base | USD 3.99, producto no consumible `pro_unlock` con el mismo identificador en ambas tiendas |
| Promoción de lanzamiento | USD 2.99 durante 2 semanas |
| Comisión de tienda | 15% si te inscribes en los programas para pequeños desarrolladores de Apple y Google (confirma requisitos en cada consola) |
| Ingreso neto por venta | Cerca de USD 3.39 a precio base, antes de impuestos |
| Costos fijos del primer año | USD 124 (Apple USD 99 al año más Google USD 25 único) |
| Punto de equilibrio | Unas 37 ventas a precio base (124 / 3.39) |

**Paywall:** una sola pantalla con tres beneficios, el precio y el botón “Restaurar compra”. Sin cuentas regresivas falsas ni textos engañosos. Puedes ajustar el precio por país en cada tienda; Ecuador usa dólares, así que no hay conversión de moneda.

## Plan de 6 semanas

Seis semanas desde el lunes 21 de diciembre de 2026, con publicación objetivo el 1 de febrero de 2027, una semana antes de Carnaval (8 y 9 de febrero según el calendario; confirma el decreto oficial de feriados). El plan supone unas 20 a 25 horas de trabajo por semana; con menos, la fecha se mueve.

| Semana | Tareas | Entregable |
| --- | --- | --- |
| 1 | Monorepo con Melos, cuentas de desarrollador, nombre y marca, paquete `split_engine` con todos los casos de prueba, esquema de Drift | Motor de cálculo con los tests en verde |
| 2 | Crear grupo y participantes, nuevo gasto (división igual y exacta), lista de gastos | Flujo crear grupo y registrar gasto funcionando |
| 3 | División por porcentaje y partes, varios pagadores, pantallas de saldos y liquidar, registro de pagos | Un evento completo de punta a punta |
| 4 | Compartir resumen (texto, imagen, PDF), dato de pago, paywall y compra única, prueba de 30 días, español e inglés, exportar datos | Versión funcional; inicia la prueba cerrada en Android |
| 5 | Pulido, accesibilidad, pruebas con grupos reales, TestFlight, capturas, textos de la ficha y política de privacidad | Versión candidata lista para revisión |
| 6 | Envío a revisión, correcciones, publicación y primera campaña | App publicada en ambas tiendas |

*Chart: Publicación el 1 de febrero, una semana antes de Carnaval (cronograma · 6 semanas, publicación el 1 de febrero)*

Plan de 6 semanas, de diciembre de 2026 a febrero de 2027\
Base y motor de cálculo\
Grupos, gastos y saldos\
Compartir y compra\
Prueba cerrada Android\
Pulido y TestFlight\
Revisión de tiendas\
Publicación\
Carnaval (8 y 9 feb)

La prueba cerrada de Android corre en paralelo con compartir, compra y pulido; la publicación cae el lunes 1 de febrero.

## Lanzamiento en tiendas

Publicación global desde el primer día, con ficha en español e inglés y marketing enfocado en Ecuador. Objetivo: 1 de febrero de 2027.

**Cuentas y cobros**

- **Google Play:** USD 25 de pago único. Ecuador admite el registro de comerciantes con pagos en USD, y la transferencia bancaria exige un saldo mínimo de USD 100 (ver fuentes).
- **Apple Developer Program:** USD 99 al año. En App Store Connect completa los acuerdos, los datos bancarios y los formularios fiscales, y confirma que tu banco sea compatible con los pagos de Apple.
- **Impuestos:** consulta con un contador sobre RUC, régimen y cómo declarar ingresos del exterior. Los compradores en Ecuador pagan IVA por servicios digitales importados; la tasa vigente se verifica con el SRI.
- **Prueba cerrada de Google:** las cuentas personales nuevas deben hacer una prueba cerrada con un mínimo de testers durante 14 días seguidos antes de pasar a producción. Confirma la cifra vigente en Play Console y recluta al menos 15 personas desde la semana 1.

**Lista de ficha y publicación**

- [ ] Verificar que el nombre esté libre en las tiendas y en el SENADI
- [ ] Título propuesto “Kenta: dividir gastos” y subtítulo con las palabras que la gente busca: dividir gastos, gastos compartidos, cuentas de viaje
- [ ] Capturas en los tamaños que exija cada tienda: crear grupo, saldos, liquidar y resumen compartido
- [ ] Video corto de 15 a 30 segundos
- [ ] Descripción en español e inglés
- [ ] Política de privacidad publicada (la app no recolecta datos) y formularios de privacidad de ambas tiendas
- [ ] Clasificación de edad y correo de soporte
- [ ] Producto `pro_unlock` probado con cuentas de prueba (sandbox en iOS, testers de licencia en Android)

**Marketing en Ecuador**

- Del 1 al 9 de febrero, campaña de Carnaval: videos cortos como “así se arruinan las amistades después de un viaje” y “quién le debe a quién en 10 segundos”, tres por semana en TikTok e Instagram Reels.
- Grupos de Facebook y WhatsApp de viajes, universidades y roommates de Guayaquil y Quito.
- El resumen gratuito lleva una línea “Hecho con Kenta” con el enlace a la tienda: es la vía de viralidad.
- Pedir reseña dentro de la app solo después de liquidar el primer evento, con la API de reseñas nativa.
- Medir cada semana: descargas, grupos creados, porcentaje que crea el segundo grupo, porcentaje que llega al paywall y conversión a compra.

**Después del lanzamiento:** en marzo, versión 1.1 con importación y exportación de grupos por QR, y lectura semanal de reseñas.

## Riesgos y decisiones pendientes

El mayor riesgo es competir contra apps conocidas; la respuesta es posicionarse en lo que ellas no ofrecen: sin cuenta, sin internet y pago único.

| Riesgo | Mitigación |
| --- | --- |
| Competencia fuerte de apps con cuenta y nube | Posicionar en sin cuenta, sin internet y pago único, con foco en español y en Ecuador |
| Sin sincronización, el grupo depende de quien lleva la cuenta | Resumen compartible en la v1; importación por QR en la v1.5 |
| La prueba cerrada de Google retrasa Android | Reclutar testers desde la semana 1; iOS puede salir antes |
| Errores de redondeo que rompen la confianza | Paquete `split_engine` con tests y la invariante de saldos igual a cero |
| Navidad y fin de año reducen tu tiempo y las revisiones tardan más | Enviar a revisión el 25 de enero, con una semana de margen antes de Carnaval |
| Cambio o pérdida de teléfono borra los datos | Exportar gratis y recordatorio periódico de respaldo |
| El pago único no cubre costos futuros | Mantener todo local, sin APIs de pago por uso |

**Decisiones pendientes**

- [ ] Horas por semana que puedes dedicar (el plan supone 20 a 25)
- [ ] Flutter para esta app, o prefieres nativo
- [ ] Precio base: USD 3.99 o 4.99
- [ ] Reservar el dominio y el usuario de Kenta en Instagram y TikTok, y revisar el SENADI
- [ ] Importación por QR en la v1 o en la v1.5

**Fuentes**

- [Google Play: ubicaciones que admiten registro de comerciantes](https://support.google.com/googleplay/android-developer/answer/9306917)
- [Google Play: pagos por transferencia bancaria](https://support.google.com/googleplay/android-developer/answer/2700656)
- [El Universo: IVA a servicios digitales importados (2020)](https://www.eluniverso.com/noticias/2020/08/21/nota/7950223/sri-servicios-digitales-pago-ecuador-internet-ley)

Las comisiones de tienda del 15% y el número de testers de la prueba cerrada son de memoria: confirma ambos en las consolas antes de decidir.
