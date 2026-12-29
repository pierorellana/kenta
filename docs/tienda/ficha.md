# Ficha de tienda (borrador)

*Textos para App Store Connect y Google Play. Los marcadores `TODO` necesitan datos que solo tienes tú.*

## Español

- **Título (máx. 30):** Kenta: dividir gastos
- **Subtítulo iOS (máx. 30):** Cuentas de viaje, sin cuenta
- **Descripción corta Google Play (máx. 80):** Divide gastos entre amigos. Sin cuenta, sin internet, pago único.
- **Palabras clave iOS (máx. 100):** dividir gastos,gastos compartidos,cuentas de viaje,deudas,roommates,saldos,quién debe a quién

**Descripción larga**

Kenta te dice quién le debe a quién después de un viaje, una cena o un departamento compartido, en segundos y sin enredos.

• Sin cuenta, sin internet y sin anuncios: tus datos viven solo en tu teléfono.
• Anota un gasto en pocos toques: quién pagó, entre quiénes se divide y listo.
• Divide por partes iguales, montos exactos, porcentajes o partes.
• Varios pagadores en un mismo gasto.
• Saldos claros y la menor cantidad de pagos para dejar todo en cero.
• Marca los pagos como hechos.
• Comparte el resumen como texto, imagen o PDF, con tus datos de pago para que te cobren fácil.
• Español e inglés, modo claro y oscuro, letra grande.
• Respaldo gratis: exporta tus datos cuando quieras.

Pruébala 30 días con todo desbloqueado: grupos ilimitados, todas las monedas, fotos de recibos y resumen en PDF. La prueba empieza cuando guardas tu primer gasto. Después, con un solo pago (sin suscripción) sigues agregando gastos y quitas la marca de los resúmenes. Tus datos nunca se bloquean: sin pagar puedes ver, compartir y exportar todo.

## English

- **Title:** Kenta: Split Expenses
- **Subtitle:** Trip bills, no account needed
- **Short description (Google Play):** Split expenses with friends. No account, no internet, one-time price.
- **Keywords:** split expenses,shared expenses,trip bills,debts,roommates,balances,who owes whom

**Long description**

Kenta tells you who owes whom after a trip, a dinner or a shared flat, in seconds and without the mess.

• No account, no internet, no ads: your data lives only on your phone.
• Log an expense in a few taps: who paid, who it is split between, done.
• Split equally, by exact amounts, percentages or shares.
• Several payers on one expense.
• Clear balances and the fewest payments to settle everything.
• Mark payments as done.
• Share the summary as text, image or PDF, with your payment details so people can pay you easily.
• Spanish and English, light and dark mode, large text.
• Free backup: export your data any time.

Try it for 30 days with everything unlocked: unlimited groups, every currency, receipt photos and PDF summaries. The trial starts when you save your first expense. After that, one payment (no subscription) lets you keep adding expenses and removes the watermark from summaries. Your data is never locked: without paying you can still view, share and export everything.

## Capturas (de la lista del plan)

Crear grupo · Gastos del grupo · Saldos · Resumen compartido. Se toman en un teléfono real (6,7" y 6,1" para iOS; teléfono y tableta de 7"/10" opcional en Google Play). Las pantallas de `tool/render_screens.dart` sirven de guía, no de captura oficial.

## Formularios de privacidad

- **Apple (Privacidad de la app):** "Datos no recopilados".
- **Google Play (Seguridad de los datos):** no se recopilan ni comparten datos; sin cifrado en tránsito porque no hay tránsito.
- **Clasificación de edad:** sin contenido sensible; las compras son dentro de la app (Pro, pago único).
- **Producto integrado:** `pro_unlock`, no consumible, mismo identificador en ambas tiendas.

## Lista pendiente (solo tú puedes hacerla)

- [ ] TODO(correo-soporte) y URL de la política publicada
- [ ] Verificar nombre libre en las tiendas y SENADI
- [ ] Crear `pro_unlock` en App Store Connect y Play Console y probar con sandbox / testers de licencia
- [ ] Enlace de tienda para la línea "Hecho con Kenta" (`TODO(enlace-tienda)` en `summary_data.dart`)
- [ ] Video corto de 15–30 s
- [ ] Prueba cerrada de Android (14 días) y TestFlight
