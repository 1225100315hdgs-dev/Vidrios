# Cotización rápida y datos exactos

> Nota: ahora la app es la **versión completa** (`docs/VERSION_COMPLETA.md`).
> Se regresaron empleados, galería, gráfica, favoritos y modo demo. Las
> secciones "Un solo usuario", "Se quitó…" y "Archivos que se borran" ya no
> aplican.

Objetivo: que el administrador haga la cotización en pocos toques, frente al
cliente, y que cada medida y precio salga exacto.

## Qué cambió

**Un solo usuario (el administrador).** Se quitaron los empleados, los códigos
de invitación y la pantalla de Usuarios. El registro solo crea "mi vidriería".
Las reglas de Firestore no cambian: el administrador sigue siendo el rol que
ya validan.

**Se quitó lo que no sirve para cotizar.** Galería de trabajos, gráfica de
ventas, favoritos del catálogo y modo demostración. Se quitó el paquete
`fl_chart` y `fake_cloud_firestore` pasó a ser solo para pruebas.

**Inicio.** Botón grande "Nueva cotización", cuántas hiciste hoy, cuántas
esperan respuesta, las que están por vencer y las recientes.

**Cotización en una pantalla** (`presupuesto_flujo_pantalla.dart`):
1. Cliente: nombre y teléfono ahí mismo. Si el teléfono ya está guardado,
   ofrece usar ese cliente (no se duplica). También "Guardados" para buscar.
2. Agregar pieza: vidrio (recuerda el último que usaste), ancho × alto ×
   piezas y "Agregar". Antes de agregarla ya ves cómo se cobra y el subtotal.
   Al agregar, los campos quedan listos para la siguiente pieza.
3. "Con detalles" abre la captura completa (mano de obra, accesorios,
   pulido, perforaciones, fotos). "Plantilla" sigue disponible.
4. Descuento, IVA y condiciones van plegados.
5. "Revisar y enviar" abre el resumen: cada pieza con su medida, la medida
   con la que se cobra, m² cobrados, precio por m² congelado y subtotal;
   avisos; totales e importe con letra. Desde ahí: "Confirmar y enviar"
   (vista previa con PDF y WhatsApp) o "Solo guardar".

## Precisión

- **Reglas de cobro claras.** Nuevo ajuste "Cobrar medidas redondeadas hacia
  arriba" (exacta, 1, 5 o 10 cm), además de área mínima, desperdicio y
  medida máxima. Ajustes > Reglas de cobro muestra un ejemplo en vivo. Cada
  pieza dice "Se cobra 95 × 60 cm · 0.5700 m² · +5% desp. = …".
- **Medidas validadas.** Errores que impiden agregar (cero, sobre la medida
  máxima) y avisos que no impiden: medida que parece escrita en metros,
  proporción poco común (dígito de más o de menos), pieza de más de 6 m²,
  precio en $0.
- **Mismo orden en toda la app: ANCHO × ALTO** (captura, detalle, PDF y
  plantillas).
- **Precio congelado.** Cada pieza guarda el precio del día. Si el catálogo
  cambia después, la cotización no cambia. En el resumen se ve si el
  catálogo hoy tiene otro precio y se puede "Usar los precios de hoy".

## Agregado después

- **Foto de la hoja de medidas del cliente.** En la cotización, sección
  "Hoja de medidas del cliente" (hasta 4 fotos, cámara o galería). Se guarda
  con la cotización, aparece en el resumen y en el detalle. Ya enviada, no se
  puede cambiar: sirve de evidencia si hay una reclamación. Se guarda en
  Firestore igual que las fotos de piezas (plan gratuito).
- **Varias medidas a la vez.** "Agregar medidas" tiene filas de
  ancho × alto × piezas. "Otra medida" agrega una fila, y en "Pzas" el botón
  Siguiente del teclado abre la siguiente. Un solo botón "Agregar N medidas"
  las suma todas con el mismo vidrio y precio; si una tiene error, no agrega
  ninguna y dice cuál.
- **Precio por m² editable.** Se llena con el del catálogo y se puede cambiar
  antes de agregar (con botón para volver al del catálogo). En una pieza ya
  agregada: menú > "Cambiar precio por m²". El precio especial solo cambia esa
  cotización, se marca "(especial)" y "Usar los precios de hoy" no lo pisa.

## Archivos que se borran

    lib/core/demo/
    lib/features/galeria/
    lib/features/usuarios/
    lib/features/catalogo/data/favoritos.dart
    lib/features/inicio/presentation/grafica_ventas.dart

El script `tool/aplicar_simplificacion.ps1` los borra y corre
`flutter pub get`.
