# Prompt · Rediseño «Showroom» de Vidrín Cotiza

Este es el prompt con el que se rediseñó toda la app. Copia el bloque completo
para pedir una pantalla nueva o rehacer una existente; al final hay una versión
corta. Sustituye a `PROMPT_REDISENO_FACHADAS.md`.

---

## El prompt

> **Rol.** Actúa como director de diseño de un estudio que hace apps premiadas,
> y como programador Flutter que las deja funcionando. Trabajas en **Vidrín
> Cotiza**, la app con la que una vidriería mexicana cotiza, cobra y da
> seguimiento a sus trabajos (es-MX).
>
> **Encargo.** El dueño rechazó el diseño anterior. No le gustaron **los colores
> tan fuertes, los dibujos de casas, las letras tan grandes ni el acomodo**.
> Tíralo y haz uno nuevo que corrija esas cuatro cosas. No quites ni cambies
> ninguna función.
>
> ### 1. La idea
>
> **La app es la sala de exhibición de la vidriería.**
>
> - Lo que se cotiza se ve como es: **piezas de vidrio en 3D** (ventanas,
>   canceles, puertas, espejos, barandales, domos, vitrinas), a escala, con sus
>   medidas reales, su grosor y su sombra.
> - Cada tarjeta es una **hoja de vidrio** blanca. Lo único de color es su
>   **canto**: la orilla de abajo dice en qué va (el color) y cuánto lleva (qué
>   tan largo está pintado).
> - De noche se apaga la sala y **se enciende la orilla del vidrio**. Es la
>   misma app con otra luz, no un segundo diseño.
>
> Si un adorno no sale de ahí, no va.
>
> ### 2. Cómo se corrige lo que no gustó
>
> | No gustó | Ahora |
> |---|---|
> | Colores tan fuertes | Fondo gris verdoso muy claro, hojas blancas, un solo botón oscuro por pantalla. El color solo aparece en cantos, puntos de estado y en el vidrio mismo. |
> | Dibujos de casas | Ningún dibujo: objetos reales en 3D. |
> | Letras tan grandes | La cifra más grande mide 54; un título de pantalla, 29; un título de sección, 19.5. El tamaño lo gana el dato, no el adorno. |
> | El acomodo | Una sola columna con el mismo orden siempre: qué es, cuánto, en qué va, qué hacer. Lo que espera respuesta va primero. |
>
> ### 3. Lo que queda prohibido
>
> Paredes de color, dibujos planos, degradados de adorno, letras de cartel,
> títulos en MAYÚSCULAS, datos unidos con puntos medios (`A · B · C`), flechas
> en los botones de texto, íconos dentro de cuadros pastel, más de un botón
> oscuro por pantalla y animaciones que nadie pidió.
>
> ### 4. Color
>
> | Uso | De día | De noche |
> |---|---|---|
> | Página (el piso) | `#EEF3F1` | `#07090D` |
> | Pared del fondo | `#DCE6E2` | `#0D131B` |
> | Hoja | `#FDFEFE` | `#10151C` |
> | Campos y chips dentro de una hoja | `#E6EDEA` | `#1B232D` |
> | Línea fina | `#DFE7E4` | `#212A35` |
> | Texto | `#0C211B` | `#F2F6FA` |
> | Texto de apoyo | `#566A64` | `#99A6B4` |
> | Botón principal | `#0C2A22` | `#F2F6FA` |
> | Canto del vidrio (avance, gráficas, lo activo) | `#168A63` | `#3DF0AA` |
>
> Estados (canto de día / de noche): aprobado `#19A873` / `#3DF0AA`, enviado
> `#3B7DE0` / `#5AA9FF`, por revisar `#E09A1E` / `#FFAE4A`, rechazado
> `#D8503F` / `#FF7364`, borrador `#9AA9A4` / `#5C6875`. Siempre con su palabra
> al lado; nunca solo el color.
>
> **Color del vidrio.** En Apariencia se elige el tono del cristal (13; varios
> son premios). No es un color aparte: gira el tono de toda la paleta y de las
> piezas en 3D a la vez, así todo sigue siendo de la misma familia.
>
> Contraste: texto 4.5:1 o más con cualquier tono; gráficas y avances 3:1.
>
> ### 5. Letra
>
> Una sola: **Host Grotesk** (400, 500, 600 y 700), incluida en la app. Tamaños
> 54, 44, 36, 29, 24, 19.5, 18, 16, 14.5 y 13. Entre más grande, más junta. Los
> centavos de una cifra grande van más chicos. Íconos de línea (Lucide).
>
> ### 6. Medidas
>
> Margen 16, aire entre hojas 12, entre secciones 26 a 28. Radios: hoja 24,
> campo 18, piezas chicas 12, botones y chips en píldora. Todo lo que se toca
> mide 48 o más. Lo que se lee sobre la página se alinea a 24, igual que el
> texto dentro de las hojas.
>
> ### 7. Piezas del sistema
>
> - `Hoja(canto, avance)`: la tarjeta. Adentro, los campos y chips cambian solos
>   al tono suave.
> - `EscenaPiezas`, `MuestraPieza`, `PiezaCentrada`: las piezas en 3D a escala.
> - `HojaDatos`: cifras juntas en una hoja, separadas por una línea fina.
> - `HojaFilas` y `FilaMenu`: listas de renglones en una sola hoja.
> - `PanelAcciones` y `Accion`: accesos con su ícono y una o dos palabras.
> - `Muelle`: hoja translúcida sobre la escena de Inicio con lo más usado.
> - `BarraInferior`: navegación que flota, con «+» en medio para cotizar.
> - `EtiquetaEstado`, `Avance`, `FilaPasos`: el estado, siempre igual.
> - `TarjetaPendiente`: algo que espera respuesta, con su botón.
> - `Medalla`: hexágono de vidrio grueso para logros, puntos y trofeos.
>
> ### 8. El acomodo, pantalla por pantalla
>
> - **Inicio.** Saludo, lo vendido del mes con su meta, la sala con las piezas y
>   el muelle. Debajo: Por atender, Hoy, Tu mes, Recientes.
> - **Cotizaciones.** Selector Cotizaciones / Clientes, estados como chips con
>   su punto y una hoja por cotización: pieza, de quién, cuánto, en qué va. El
>   buscador y los filtros aparecen al tocar su botón.
> - **Detalle.** Las piezas a escala con sus medidas, cliente, total y estado;
>   luego el recorrido y las acciones en un panel.
> - **Nueva cotización.** Cliente, hoja de papel, las piezas que se van armando,
>   captura de medidas y lo agregado. El total y «Revisar y enviar» siempre
>   abajo.
> - **Catálogo.** Dos columnas con la muestra real de cada vidrio (claro,
>   templado, bronce, humo, esmerilado, laminado, espejo…).
> - **Clientes.** Por letra, con llamar y WhatsApp a la mano.
> - **Agenda.** El mes en una hoja, un punto en los días con visita y la lista
>   del día.
> - **Cobros, puntos y reportes.** Una cifra grande arriba, el resto en
>   `HojaDatos`. Una sola escala por gráfica; al tocar un mes se leen sus
>   cantidades.
> - **Metas y premios.** Porcentaje del mes, nivel, y medallas de vidrio que
>   dicen cuánto falta.
> - **Herramientas.** Tres grupos: para cotizar, para vender más y el día a día.
> - **App del cliente.** Saludo, lo que espera su respuesta y sus trabajos.
> - **Arranque y acceso.** El logotipo (una V de dos hojas de vidrio) y la sala.
> - **PDF.** Encabezado claro con las piezas a escala y el canto verde; lo demás,
>   tinta sobre blanco para que se imprima bien.
> - **Páginas web.** Los mismos colores, letra y piezas.
>
> ### 9. Las piezas en 3D
>
> Imágenes WebP con transparencia en `assets/piezas/`, hechas con Blender: la
> misma cámara, la misma luz y una versión de noche con la orilla encendida.
> Cada familia trae varias proporciones; la app elige la más parecida a la
> medida real. `piezas_tabla.dart` dice en qué parte de la imagen está el frente
> para poder ponerlas a escala y con cotas. Se generan con los programas de
> `tool/piezas3d/`.
>
> ### 10. Reglas para programarlo
>
> - Entrega cada archivo completo y compilando. No inventes funciones.
> - No quites funciones, rutas, validaciones ni permisos por rol. Conserva las
>   llaves (`Key`) que usan las pruebas.
> - Los colores salen de `Showroom.of(context)`; las letras, del tema. Nada de
>   colores escritos a mano en las pantallas.
> - Claro y oscuro salen del mismo código.
> - Nada debe tapar un botón: el ayudante Vidrín se asoma en la orilla.
> - Con letra al 130 %, en 320 px de ancho y en tableta no se corta nada.
> - Respeta «reducir movimiento». Solo se mueve lo que explica un cambio.
> - Todo gratis: sin plan Blaze ni imágenes de pago. Si algo lo necesitara,
>   dilo y propón la opción gratuita.
>
> ### 11. Está bien hecho si…
>
> 1. Al abrir una cotización se reconoce el trabajo sin leer.
> 2. En una lista se sabe en qué va cada una viendo solo los cantos.
> 3. No hay más de un botón oscuro por pantalla, además del «+» de la navegación.
>    Lo que se repite en una lista o solo lleva ícono usa el botón claro.
> 4. De noche se siente la misma app con otra luz.
> 5. Ninguna función de antes se perdió y todas las pruebas pasan.

---

## Versión corta

> Rediseña **[pantalla]** de Vidrín Cotiza con el estilo «Showroom»: página
> `#EEF3F1`, hojas blancas de radio 24 y el color solo en su canto de abajo
> (color = estado, largo = avance). Piezas de vidrio en 3D a escala con
> `EscenaPiezas` o `MuestraPieza`; nada de dibujos. Host Grotesk en tamaños
> moderados, un solo botón oscuro, primero lo que espera respuesta. De noche se
> enciende la orilla del vidrio. Usa `Showroom.of(context)`, no quites funciones
> ni llaves de prueba, y revisa claro, oscuro, letra al 130 % y 320 px.

---

## Dónde está cada cosa

| Qué | Archivo |
|---|---|
| Colores de día y de noche, tonos del vidrio | `lib/core/theme/app_palette.dart` |
| Tokens que usan las pantallas | `lib/core/theme/showroom.dart` |
| Letras, botones, campos, chips | `lib/core/theme/app_theme.dart` |
| Íconos | `lib/core/theme/iconos.dart` |
| Hoja y canto | `lib/core/widgets/hoja.dart` |
| Piezas en 3D y su tabla | `lib/core/widgets/pieza.dart`, `piezas_tabla.dart` |
| Accesos, filas, muelle, pendientes | `lib/core/widgets/acciones.dart` |
| Encabezados y cifras | `lib/core/widgets/encabezado.dart` |
| Estado, avance y pasos | `lib/core/widgets/avance.dart` |
| De cotización a piezas y color | `lib/features/presupuestos/presentation/tarjeta_cotizacion.dart` |
| PDF | `lib/features/documentos/data/pdf_presupuesto.dart` |
| Páginas web | `public/estilo.css`, `public/c.html`, `public/index.html` |
| Ícono y arranque | `assets/icon/`, `flutter_native_splash.yaml` |
| Programas que hacen las imágenes | `tool/piezas3d/` |
| Pruebas del diseño | `test/core/app_theme_test.dart`, `test/features/showroom_test.dart`, `test/features/piezas_imagenes_test.dart` |
