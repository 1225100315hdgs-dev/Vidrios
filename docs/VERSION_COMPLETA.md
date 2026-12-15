# Versión completa

Esta versión junta todo lo de la app original, la cotización rápida, las
notificaciones, el trabajo sin internet y dos funciones nuevas.

## De la app original

- **Empleados**: el administrador invita con un código de 6 letras
  (Ajustes > Usuarios). Los empleados tienen descuento máximo, no cambian el
  IVA ni el precio por m² del catálogo.
- **Galería de trabajos** con fotos de antes y después.
- **Inicio** con resumen del mes, gráfica de ventas de 6 meses, accesos
  rápidos y cotizaciones por vencer.
- **Favoritos** en el catálogo.
- **Modo demostración** (solo en modo debug) para probar sin cuenta.

## Cotización rápida (todo en una pantalla)

- Cliente escrito ahí mismo (si el teléfono ya existe, ofrece usarlo).
- Foto de la hoja de medidas del cliente (evidencia; ya enviada no cambia).
- Varias medidas a la vez con un solo "Agregar".
- Precio por m² editable (solo administrador), marcado como "especial".
- Reglas de cobro visibles (redondeo, área mínima, desperdicio).
- Avisos de posibles errores de captura.
- Resumen antes de enviar con precios congelados.
- Mismo orden en toda la app: ANCHO × ALTO.

Detalle: `docs/SIMPLIFICACION.md` (las secciones de cotización y precisión).

## Notificaciones

Recordatorios automáticos de seguimiento y "vence mañana", y push de Firebase.
Detalle: `docs/NOTIFICACIONES.md`.

## Sin internet

- Firestore guarda todo en el teléfono y lo sube al reconectar.
- Ahora las pantallas ya **no se quedan "guardando…"** sin internet: guardar
  clientes, catálogo, configuración, galería, cambios de estado y borradores
  espera la confirmación 4 segundos; si no llega, sigue (el cambio ya está en
  el teléfono). Archivo: `lib/core/firebase/sin_conexion.dart`.
- Las cotizaciones nuevas sin internet llevan folio temporal y reciben el
  definitivo al reconectar.
- Arriba del menú inferior aparece **"Sin internet · N cambios guardados en el
  teléfono"** o **"Subiendo N cambios…"**. Archivo:
  `lib/core/firebase/estado_sincronizacion.dart` (usa los metadatos de
  Firestore, sin paquetes extra).
- Necesitan internet: crear cuenta, iniciar sesión por primera vez, invitar
  empleados y eliminar la cuenta.

## Funciones nuevas

1. **Medidas en cm, m, mm o pulgadas.** En "Agregar medidas" eliges la
   unidad (se recuerda). También se puede escribir la unidad: `1.20m`,
   `1205mm`, `48"`, `47 1/2"`. Debajo se ve la conversión a cm. Todo se
   guarda y se cobra en cm. Archivo: `lib/core/utilidades/medida_texto.dart`.
2. **Lista de corte para el taller.** En el detalle de una cotización, botón
   de tijeras: piezas agrupadas por vidrio, ancho × alto × cantidad, pulido y
   perforaciones, m² por vidrio, sin precios. "Mandar al taller" la comparte
   por WhatsApp u otra app. Archivo:
   `lib/features/presupuestos/domain/lista_corte.dart`.

## Pruebas nuevas

`test/core/medida_texto_test.dart`, `test/features/lista_corte_test.dart`,
`test/core/recordatorios_test.dart`, más las de navegación (empleado y
administrador).
