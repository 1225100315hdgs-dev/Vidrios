# Notas de versión

Cada entrega sube el número de `version:` en `pubspec.yaml`
(antes del `+` la versión visible; después, la compilación).

## Próxima versión (se numera 1.0.3 cuando las tiendas aprueben la 1.0.2)

**Diseño nuevo en toda la app: «Showroom»**
- La app es la sala de exhibición de la vidriería: fondo claro, hojas blancas y
  lo que se cotiza en 3D (ventanas, canceles, puertas, espejos, barandales,
  domos y vitrinas), a escala y con sus medidas.
- El color ya no llena la pantalla: va en la orilla de abajo de cada hoja y dice
  en qué va (el color) y cuánto lleva (qué tan largo está pintado).
- De noche se apaga la sala y se enciende la orilla del vidrio.
- Letra nueva (Host Grotesk) en tamaños moderados e íconos de línea, incluidos
  en la app: se ven igual sin internet.
- Acomodo nuevo: Inicio con lo vendido, la sala, los accesos y luego lo que
  espera respuesta; Herramientas en tres grupos; Inventario por categoría;
  Clientes por letra.
- Navegación flotante con «+» en medio para cotizar.
- Catálogo con la muestra real de cada vidrio (claro, templado, bronce, humo,
  esmerilado, laminado, espejo).
- Logros, puntos y trofeos son medallas de vidrio; su color dice qué tan
  difíciles son.
- 13 colores de vidrio en Ajustes › Apariencia (varios son premios): tiñen las
  piezas, el fondo y los botones a la vez.
- El PDF abre con las piezas del cliente a escala y gasta menos tinta.
- La página web del cliente, el aviso de privacidad, los términos, el ícono (una
  V de dos hojas de vidrio) y la pantalla de arranque llevan el mismo diseño.
- Se adapta a letra grande, teléfonos angostos y tabletas.

**Cambios que se notan**
- La app abre en modo claro la primera vez; se cambia con el botón de sol y luna.
- En Cotizaciones, el buscador y los filtros se abren con su botón.
- Vidrín se asoma en la orilla para no tapar los botones; sigue moviéndose a
  donde lo arrastres.
- Un solo botón oscuro por pantalla: lo principal. «Agregar producto» y «Nuevo
  cliente» son botones claros arriba a la derecha.
- En la página del cliente ya no se pide anticipo de una cotización vencida o
  rechazada.
- El aviso de privacidad dice que los datos de cobro se guardan en la nube, como
  funciona la app desde que el cliente puede pagar.

**Corregido después de usar la app completa, como una vidriería**

Pagos y cuentas
- El cliente ya ve en qué va su pago y recibe el aviso cuando se lo confirmas.
- Al dar anticipo ya se puede registrar el resto; en Cobros aparece quién te
  debe y cada pago cuenta en su mes. Si un pago «no llegó», puedes registrar
  otro.
- El aviso de pago de una cotización cancelada ya se puede cerrar.
- Eliminar la cuenta borra todo (antes se detenía a medias) y dice la verdad: el
  dueño borra el negocio, un socio o un cliente solo su cuenta. También quita
  los recordatorios y lo guardado en el teléfono.
- Cerrar sesión funciona sin internet.

Cotizar
- El último cambio de un borrador no se pierde si sales enseguida.
- Un borrador recuperado sin cliente ya no dice «null» ni se deja guardar así.
- «$1,250» y «1,200» se leen como mil y pico, y «1,205 mm» como 120.5 cm.
- Se aceptan teléfonos pegados con +52, +52 1 o 044.
- «Deshacer» ya no se queda en otras pantallas.
- Leer una hoja no borra las medidas que ya habías escrito.
- El PDF se puede mandar aunque el teléfono no pueda mostrarlo.

Sin internet
- Los botones ya no se quedan pensando y guardar es inmediato.
- El folio definitivo llega solo al volver la señal, sin cerrar la app.
- El precio de un vidrio se puede cambiar sin señal.
- Los mensajes dicen la verdad: qué se guardó y qué hay que repetir.

Pantallas
- Letra grande, teléfonos chicos y teléfono acostado: nada se sale ni se corta.
- Los cuadros con campos se deslizan cuando sale el teclado.
- Si el cliente pasa a recoger, ya no se habla de instalación.
- Inicio no dice «Todo en orden» con un pago por confirmar.
- El premio del regalo se aplica al tocar «Usarlo ahora».
- Inventario: «Entró» o «Se usó» en vez del signo de menos, y no baja de cero.
- El catálogo de ejemplo no se repite al cargarlo otra vez.
- Lo que alguien borró dice «ya no existe» en vez de cargar sin fin.
- Los botones de WhatsApp, llamar y mapa avisan si el teléfono no puede abrirlos.
- El ícono de los avisos en la barra de estado es una ventana, no un cuadro
  blanco.
- En la app del cliente, «atrás» regresa a la primera pestaña antes de salir.

**Por dentro**
- Las reglas de Firestore cambiaron: hay que publicarlas (lo hace
  `PREPARAR_APP.cmd`).
- `test/features/a_fondo_test.dart` cuida que estos errores no regresen.
- Se quitó el paquete de gráficas (`fl_chart`): se dibujan con código propio.
- El prompt con el que se hizo está en `docs/PROMPT_REDISENO_SHOWROOM.md` y los
  programas de las piezas en 3D, en `tool/piezas3d/`.

## v1.0.0 (1.0.0+1) — diciembre 2026
Primera versión, enviada a Huawei AppGallery.

**Funciones**
- Cotización en una sola pantalla con varias medidas a la vez.
- Medidas en cm, m, mm y pulgadas (con fracciones).
- Foto de la hoja de medidas del cliente.
- Precio por m² editable, reglas de redondeo, descuento e IVA.
- Resumen antes de enviar y precios congelados.
- PDF para compartir y lista de cortes para el taller.
- Plantillas, catálogo con favoritos, galería de trabajos y gráfica de ventas.
- Empleados con código de invitación y permisos limitados.
- Recordatorios locales y notificaciones push (Firebase Cloud Messaging).
- Funciona sin conexión.
- Modo demostración.
- Herramientas: simulador visual, medir con foto (pasa las medidas a la
  cotización), asistente de vidrio, guía de cuidados y mensajes rápidos.
- Seguimiento del trabajo con línea de tiempo animada y aviso al cliente.
- Agenda de visitas técnicas con calendario y recordatorios en el teléfono.
- Programa de puntos por cliente (compras, recomendaciones y canje).
- Tablero "Hoy" en Inicio.
- Portal del cliente: enlace web para ver, aprobar y seguir su trabajo.
- Cobros y anticipos con liga de pago y CLABE.
- Firma de conformidad del cliente (también en el PDF).
- Optimizador de cortes por hoja de vidrio.
- Inventario con aviso de material por agotarse.
- Reportes del negocio y exportación a CSV.
- Inteligencia artificial (Gemini por Firebase AI Logic): leer hoja de
  medidas con foto, asistente por chat con el catálogo, mejorar mensajes y
  analizar reportes; límite de 60 usos diarios por teléfono.
- Vidrín: personaje de la IA en una burbuja flotante que abre su ventana de chat.
- Aspecto: barra de navegación flotante de vidrio, fondo con luces que se mueven
  despacio, tarjetas con canto de cristal, nuevo encabezado de Inicio con resumen,
  accesos con ícono en degradado, recientes con inicial del cliente y cifras alineadas.
- Innovación: buscador universal (clientes, cotizaciones, herramientas o pregunta a
  Vidrín), "Vidrín te avisa" con avisos inteligentes calculados en el teléfono,
  reflejo de luz que sigue al dedo, números que cuentan al aparecer y vibración ligera.
- Nueva paleta: azul cristal #4FC3F7, turquesa #26C6DA y botones de acción en
  ámbar #FFB300.

**Limitaciones conocidas**
- En teléfonos Huawei sin servicios de Google no llegan las notificaciones
  push; los recordatorios locales sí funcionan.
- Los recordatorios son aproximados: Android puede retrasarlos unos minutos
  para ahorrar batería.
- Las fotos se guardan comprimidas dentro de Firestore (plan gratuito), por
  eso tienen un tamaño máximo.
- Solo Android. No hay versión para iPhone ni web.
- Medir con foto da una medida aproximada (el margen se muestra en pantalla);
  la medida para cortar se toma con flexómetro.
