# Notas de versión

Cada entrega sube el número de `version:` en `pubspec.yaml`
(antes del `+` la versión visible; después, la compilación).

## Próxima versión (se numera 1.0.3 cuando las tiendas aprueben la 1.0.2)

**Diseño nuevo en toda la app: «Fachadas»**
- Cada cotización es una casa: la pared es del color del cliente, las ventanas
  son sus piezas a escala y la luz dice en qué va (se enciende al aprobarse).
- Inicio con el cerro que se ilumina conforme se cumple la meta del mes. El sol
  es el botón para cambiar entre claro y oscuro.
- Navegación nueva: barra de tinta con una ventana encendida en medio para
  cotizar.
- Letras nuevas (Big Shoulders y Onest) incluidas en la app: se ven igual sin
  internet.
- Catálogo con el vidrio visto a través de una ventana, agenda como fachada,
  reportes con edificios, metas y premios con ventanas que se llenan de luz.
- 13 pinturas para la fachada en Ajustes › Apariencia (varias son premios).
- El PDF abre con la pared del cliente y sus piezas a escala; el total sale
  grande y alineado con la tabla.
- La página web del cliente, el aviso de privacidad, los términos, el ícono y
  la pantalla de arranque llevan el mismo diseño.
- Se adapta a letra grande, teléfonos angostos y tabletas.

**Cambios que se notan**
- La app abre en modo claro la primera vez; se cambia tocando el sol.
- En Catálogo y Clientes el botón para agregar está junto al buscador.
- En la revisión de la cotización, «Solo guardar» está arriba a la derecha.

**Por dentro**
- Se quitó el paquete de gráficas (`fl_chart`): se dibujan con código propio.
- El prompt con el que se hizo está en `docs/PROMPT_REDISENO_FACHADAS.md`.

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
