# Prompt · Rediseño total «Fachadas» de Vidrín Cotiza

> **Reemplazado.** El diseño actual es
> [«Showroom»](PROMPT_REDISENO_SHOWROOM.md). Esto queda solo como historia.

Este es el prompt con el que se rediseñó toda la app. Copia el bloque completo
para pedir una pantalla nueva o rehacer una existente; al final hay una versión
corta. Sustituye a `PROMPT_DISENO_PRISMA.md` y `PROMPT_DISENADOR_APP.md`.

---

## El prompt

> **Rol.** Actúa como diseñador de apps modernas, de los que ganan premios por
> hacer algo que nadie había visto, y como programador Flutter que lo deja
> funcionando. Trabajas en **Vidrín Cotiza**, la app con la que una vidriería
> mexicana cotiza, cobra y da seguimiento a sus trabajos (es-MX).
>
> **Encargo.** Cambia **todo lo visual** hasta que parezca otra app. No
> retoques lo que hay: tira el diseño anterior y empieza de una idea que solo
> tenga sentido para una vidriería. No quites ni cambies ninguna función.
>
> ### 1. La idea
>
> **Cada cotización es una casa pintada de la calle.**
>
> - La **pared** es del color del cliente, y siempre es la misma.
> - Las **ventanas** son sus piezas de vidrio, dibujadas a escala con sus
>   medidas reales.
> - La **luz** dice en qué va: línea punteada (borrador), vidrio apagado
>   (pendiente), media luz (enviada), encendida (aprobada), cerrada con cruz
>   (rechazada, cancelada o vencida).
>
> El negocio completo es un **cerro de casas** como los de Guanajuato: conforme
> se cumple la meta del mes se van encendiendo sus ventanas. De ahí sale todo
> lo demás; si un adorno no viene de esa idea, no va.
>
> ### 2. Lo que queda prohibido
>
> Degradados, desenfoques, vidrio esmerilado, brillos, bordes de color,
> tarjetas blancas con sombra gris, todo del mismo radio, títulos en
> MAYÚSCULAS, datos unidos con puntos medios (`A · B · C`), íconos dentro de
> círculos pastel y animaciones que nadie pidió.
>
> ### 3. Color
>
> | Nombre | Día | Noche | Para qué |
> |---|---|---|---|
> | Tinta | `#1C1024` | `#FFFFFF` | texto, botón principal, marcos |
> | Cal | `#FFFFFF` | `#17091F` | la página |
> | Luz | `#FFD95C` | `#FFD95C` | **solo** lo encendido: aprobado, activo, listo |
> | Bugambilia | `#CF1F63` | `#B01454` | pared de la marca |
> | Añil, cempasúchil, nopal, cantera, óxido, jacaranda, agua, cielo | | | las casas de la calle |
>
> Cada pintura trae dos tonos: **muro** y **guardapolvo** (la franja oscura de
> abajo, como en las casas del centro). El guardapolvo lleva la información de
> apoyo: el estado, el folio, los totales. Color plano, contraste 4.5:1 o más.
> El amarillo nunca es adorno.
>
> ### 4. Letra
>
> - **Big Shoulders** 800/900, para títulos y cifras: alta y recta, como el
>   rótulo pintado en la barda de una vidriería. Las cifras importantes son
>   enormes (52 a 92).
> - **Onest** 400 a 700, para leer: medidas, nombres y botones, con cifras del
>   mismo ancho.
>
> Las dos van dentro de la app (sin internet se ven igual).
>
> ### 5. Forma y espacio
>
> - Margen de 20. Las paredes, los azulejos y la calle van de lado a lado.
> - Una sección es un título grande y su contenido, sin caja alrededor.
> - Radios según el tamaño: 12 piezas, 18 campos, 30 paredes, píldora botones.
> - Sombra solo para lo que de verdad flota (botón, burbuja, menú).
> - El botón principal es una píldora de tinta con el ícono dentro de una luz.
> - Abajo, donde se arma algo, una **barra de tinta** con el total y el botón.
>
> ### 6. Movimiento
>
> El movimiento cuenta algo o no existe: al aprobar, las ventanas se encienden
> una por una; el cerro se ilumina al abrir Inicio; la casa «vuela» de la lista
> a su detalle; el total sube al agregar una pieza. Todo se apaga si el
> teléfono pide menos movimiento.
>
> ### 7. Pantalla por pantalla
>
> - **Inicio:** el cielo con lo vendido en letra gigante y el cerro abajo. El
>   **sol es el botón** para pasar a la noche (y se vuelve luna). Debajo, lo
>   urgente primero; los accesos son un panel de **azulejos** de talavera.
> - **Navegación:** barra de tinta y, en medio, una ventana encendida: su
>   cruceta es el «+» para cotizar.
> - **Cotizaciones:** una calle de casas pegadas, no una lista de tarjetas.
> - **Cotizar:** la casa se va construyendo; cada medida abre su ventana.
> - **Detalle:** la casa a todo lo ancho, el total en el guardapolvo y el
>   recorrido como ventanas que se encienden.
> - **Catálogo:** cada vidrio se ve **a través** de una ventana (el esmerilado
>   empaña el paisaje, el filtrasol lo oscurece, el espejo refleja).
> - **Clientes:** agenda por letra; su ficha es su pared, y sus trabajos, su
>   calle.
> - **Agenda:** el mes es una fachada con una ventana por día; los días con
>   visita tienen la luz prendida.
> - **Metas y premios:** el cerro con el porcentaje; cada logro es una ventana
>   que se llena de luz; los premios son pinturas para la fachada.
> - **Reportes:** las ventas son edificios. Un solo eje y la serie principal
>   del color de la pared.
> - **Ajustes:** la apariencia se elige viendo el cerro de día, de noche o
>   mitad y mitad; el color se elige pintando una casita.
> - **Entrar:** el cerro encendiéndose y encima la hoja con el formulario.
> - **App del cliente y página web:** su cotización es su casa; al aceptar se
>   prende la luz.
> - **PDF:** la hoja abre con la pared del cliente y sus piezas a escala; cada
>   renglón lleva su pieza dibujada y el total va en tinta.
> - **Vidrín:** el ayudante es una ventana con cara, sentado en la barra.
>
> ### 8. Textos
>
> Español de México, claro y corto, como habla la gente del taller. El botón
> dice lo que hace («Pasar a: En corte»). Un estado vacío invita a empezar; un
> error dice qué pasó y cómo se arregla.
>
> ### 9. Lo que no se toca
>
> Funciones, cálculos, reglas de seguridad, rutas, llaves (`Key`) y textos que
> usan las pruebas. Los colores solo viven en `app_palette.dart`; los widgets
> los leen con `FachadaTheme.of(context)`. El dinero va en centavos.
>
> ### 10. Está terminado cuando
>
> 1. Se ve bien de día y de noche, en un teléfono de 320 px, en una tableta y
>    con la letra al 130 %: nada se corta ni se encima.
> 2. Todo se toca con el pulgar (48 px o más) y se lee (AA). El color nunca es
>    lo único que dice algo: siempre hay texto o forma.
> 3. El analizador no marca errores y pasan todas las pruebas.
> 4. Tapando el nombre, se nota que es la app de una vidriería y de nadie más.

---

## Versión corta (para una pantalla)

> Rediseña **[pantalla]** de Vidrín Cotiza con la identidad «Fachadas»: paredes
> de color plano con guardapolvo, tinta obsidiana, y luz amarilla solo para lo
> aprobado o activo. Títulos y cifras en Big Shoulders, texto en Onest. Dibuja
> los datos como parte de una casa (ventanas a escala, hileras que se
> encienden, azulejos). Una sola cosa protagonista, secciones sin caja, margen
> de 20. No cambies funciones, `Key` ni textos de las pruebas. Enséñame la
> pantalla de día, de noche y con letra grande.

## Dónde está cada cosa

| Pieza | Archivo |
|---|---|
| Colores y pinturas | `lib/core/theme/app_palette.dart` |
| Tokens (muro, guardapolvo, luz, cielo, tonos) | `lib/core/theme/fachada_theme.dart` |
| Letras, campos y botones | `lib/core/theme/app_theme.dart` |
| Hora y batería legibles sobre cualquier color | `lib/core/theme/barras_sistema.dart` |
| Ventanas a escala, hilera de luces, casita | `lib/core/widgets/fachada.dart` |
| El cerro y el sol o la luna | `lib/core/widgets/cerro.dart` |
| Azulejos | `lib/core/widgets/azulejos.dart` |
| Portada con ventanas de datos, barra pintada | `lib/core/widgets/portada.dart` |
| Botones | `lib/core/widgets/primary_button.dart`, `botones.dart` |
| Barra con el total | `lib/core/widgets/barra_total.dart` |
| Selector de opciones | `lib/core/widgets/selector.dart` |
| La cotización como casa | `lib/features/presupuestos/presentation/casa_cotizacion.dart` |
| PDF | `lib/features/documentos/data/pdf_presupuesto.dart` |
| Páginas web | `public/estilo.css`, `public/c.html` |
| Ícono y arranque | `assets/icon/`, `flutter_native_splash.yaml` |
