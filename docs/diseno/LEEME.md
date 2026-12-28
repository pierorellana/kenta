> **Material histórico.** El prototipo, las capturas y los colores de este archivo son del **diseño inicial (verde musgo, Inter)**. La app actual cambió: paleta ciruela/titanio y carbón, Roboto + Noto Serif, barra inferior en el grupo, botones abajo. La fuente de verdad visual es hoy el código (`packages/core_ui`) y `docs/decisiones.md` (#99 en adelante). Los logos de `logo/` siguen vigentes.

# Kenta · proyecto completo (diseño del MVP)

Kenta es una app para dividir gastos entre amigos: sin cuentas, sin internet obligatorio, pago único (US$3.99) después de 2 grupos gratis.

## Qué hay en cada carpeta

**1-prototipo/**
- `Kenta-prototipo.html`: el prototipo completo en un solo archivo. Ábrelo con doble clic en cualquier navegador. Tiene las 7 pantallas, la navegación entre ellas, todas las animaciones y los controles que funcionan (marcar pagos en Saldos, elegir entre quién se divide en Nuevo gasto). A la izquierda hay un índice para saltar a cualquier pantalla.
- `capturas/`: una imagen por pantalla (780 x 1688 px).

**2-logo/**
- `apple-app-store-1024.png`: ícono para App Store, cuadrado y sin transparencia (Apple le pone las esquinas).
- `google-play-512.png`: ícono para la ficha de Google Play.
- `android-adaptativo-primer-plano-432.png` y `android-adaptativo-fondo-432.png`: las dos capas del ícono adaptativo de Android.
- `kenta-icono-redondeado-1024.png`, `-oscuro-` y `-crema-`: las tres versiones de color con esquinas redondeadas, para web, redes y presentaciones.
- Los mismos en `.svg`, que se pueden escalar sin perder calidad.

**3-plan/**
- `Plan-de-trabajo-Kenta.pdf` (y `.md`): el plan de trabajo con alcance del MVP, modelo de datos, algoritmo de división, stack Flutter, estrategia de precio, cronograma y lanzamiento. El `.md` no incluye el dibujo del cronograma; el PDF sí.

**4-fuentes-claude-design/**
- `prototipo/` y `logo/`: los archivos fuente de los dos diseños (`canvas.json` + un `.dc.html` por pantalla). Sirven para volver a abrir y editar los diseños dentro de Claude. Fuera de Claude no se ven por sí solos: para eso usa `Kenta-prototipo.html`.

## Flujo de pantallas
Bienvenida → Grupos → Gastos del grupo ⇄ Saldos → Nuevo gasto. Desde Grupos también: Nuevo grupo → Desbloquear Pro (al llegar al límite de 2 grupos gratis).

## Sistema visual
- Colores: verde profundo `#283B32`, verde musgo `#40584A`, crema `#ECE6DC`; fondo blanco `#FFFFFF` con un degradado menta (`#D9EBDC` → `#FFFFFF`) que baja desde arriba; positivo `#2A6F47`, negativo `#B3402F`.
- Tipografía: la del sistema en iOS (SF Pro); Inter como respaldo. El nombre "kenta" del logo usa Outfit 600.
- Formas: tarjetas con esquinas de 16 px, botones principales en píldora de 52 px, controles de al menos 44 px de alto.
- Animaciones: entrada de pantalla con deslizamiento, títulos y montos que giran hacia arriba, tarjetas que aparecen en cascada, botones que se hunden al tocarlos, logo que flota, brillo que se mueve en el fondo, selector Gastos/Saldos con pastilla que desliza y círculos que cambian de color. Se desactivan si el teléfono tiene "reducir movimiento".

## Lo que falta (a propósito)
- El código de la app (Flutter) todavía no está hecho; el plan de trabajo marca la semana del 21 de diciembre como inicio.
- La tipografía Inter se descarga de Google Fonts cuando hay internet; sin internet se usa la del sistema.
