# Prompt de diseño · Identidad «Prisma» de Vidrín Cotiza

> **Ya no se usa.** Se guarda como historia del proyecto. El diseño vigente es
> [«Showroom»](PROMPT_REDISENO_SHOWROOM.md).

Usa este prompt cada vez que se cree o se cambie una pantalla.

> Diseña la pantalla para **Vidrín Cotiza**, app de cotizaciones para vidrierías
> (Flutter, Material 3, es-MX). Estilo **Cristal nocturno con luz de prisma**:
>
> 1. **Fondo:** `FondoCristal` (azul noche en oscuro, cielo claro en claro).
> 2. **Superficies:** todo contenido va en `GlassCard`. En oscuro su canto se
>    ilumina con los colores del prisma (cielo → turquesa → lavanda); en claro,
>    canto blanco. No uses `Card` ni contenedores grises planos.
> 3. **Encabezado:** las pantallas principales abren con `EncabezadoHero`
>    (degradado, ícono, título, `LineaPrisma`, subtítulo y hasta 3 cifras). Los
>    haces de luz diagonales (`PintorPrisma`) van detrás, muy tenues.
> 4. **Secciones:** agrupa con `Seccion` (barrita prisma vertical + título en
>    mayúsculas + ícono de color). Una idea por sección.
> 5. **Color:** íconos y avatares con `colorVivo` / `coloresPara` (siempre el mismo
>    color para el mismo dato). El ámbar queda solo para la acción principal.
> 6. **Navegación:** barra inferior flotante; la pestaña activa lleva pastilla
>    con degradado prisma y brillo. «Atrás» en una pestaña regresa a Inicio; en
>    Inicio pide tocar otra vez para salir. Al cambiar de pestaña, desvanecido y
>    leve subida (0.28 s) sin perder el estado.
> 7. **Movimiento:** listas con `EntradaEscalonada`, botones con `PressableScale`,
>    cifras con `NumeroAnimado`. Todo se apaga si el teléfono pide menos animación.
> 8. **Orden:** primero lo urgente, luego las acciones, luego los números.
> 9. **Texto:** español de México, frases cortas, sin tecnicismos; dinero en
>    pesos con `formatoMoneda` (internamente en centavos).
> 10. **Accesibilidad:** contraste AA, toques ≥ 48 px, `Semantics` en botones de
>     solo ícono, funciona en claro, oscuro y automático.
>
> No quites funciones ni cambies llaves (`Key`) que usan las pruebas.

## Prisma 2 · Fluidez (agregar a cualquier pantalla nueva)

> 11. **Transiciones compartidas:** cuando una lista abre un detalle, el avatar
>     vuela de la tarjeta al encabezado con `HeroSuave(etiqueta: 'tipo_<id>')`
>     (misma etiqueta en los dos lados, única por pantalla).
> 12. **Recorrido visible:** todo lo que avanza por estados muestra sus pasos
>     (`RecorridoCotizacion`): pasos hechos con el degradado prisma, el actual
>     con brillo, y el final en rojo si se rechazó, canceló o venció.
> 13. **Números con decimales fijos:** medidas `Numero.medida` (1 decimal),
>     áreas `Numero.area` (2 decimales), dinero `Dinero.formatear` (centavos).
> 14. **«Atrás» predecible:** en una pestaña regresa a Inicio sin preguntar.

## Dónde vive cada pieza

| Pieza | Archivo |
|---|---|
| `prismaColores`, `degradadoPrisma`, `LineaPrisma`, `PintorPrisma` | `lib/core/widgets/prisma.dart` |
| `GlassCard` (canto prismático) | `lib/core/widgets/glass_card.dart` |
| `EncabezadoHero`, `colorVivo`, `BarraBusqueda` | `lib/core/widgets/moderno.dart` |
| `Seccion` | `lib/core/widgets/comunes.dart` |
| Barra inferior | `lib/core/widgets/barra_inferior.dart` |
| `HeroSuave` | `lib/core/widgets/moderno.dart` |
| `RecorridoCotizacion` | `lib/features/presupuestos/presentation/recorrido_cotizacion.dart` |
| Atrás a Inicio y transición de pestañas | `lib/features/inicio/presentation/shell_principal.dart` |
