# Herramientas

Pantalla **Herramientas** (Inicio › Herramientas, o Ajustes › Herramientas).

- **Simulador, medir con foto, asistente, guía de cuidados y mensajes rápidos**
  funcionan sin internet y no guardan nada en Firebase.
- **Agenda, seguimiento, puntos, inventario, firma y portal** sí guardan datos
  (`visitas`, `seguimiento`, `puntos`, `inventario`, `firmas`, `publicos`).
  Después de actualizar la app publica las reglas y páginas nuevas:
  `firebase deploy --only firestore,hosting`.

| Herramienta | Para qué | Archivo |
|---|---|---|
| Simulador visual | Enseñarle al cliente cómo se vería su ventana, cancel o espacio con otro acabado | `herramientas/presentation/simulador_pantalla.dart` |
| Medir con foto | Medida aproximada para cotizar sin ir a medir | `medir_foto_pantalla.dart`, `domain/medicion_foto.dart` |
| Asistente de vidrio | Recomendar vidrio, grosor y acabado | `asistente_pantalla.dart`, `domain/asistente_vidrio.dart` |
| Guía de cuidados | Mandar consejos de limpieza al entregar | `guia_cuidados_pantalla.dart`, `domain/guia_cuidados.dart` |
| Mensajes rápidos | Plantillas de WhatsApp | `mensajes_rapidos_pantalla.dart`, `domain/mensajes_rapidos.dart` |
| Agenda de visitas | Ir a medir sin olvidar citas | `features/agenda/` |
| Trabajos en proceso | Seguimiento estilo pedido a domicilio | `features/trabajo/` |
| Programa de puntos | Premiar compras y recomendaciones | `features/puntos/` |
| Tablero "Hoy" | Visitas del día y trabajos en el taller, en Inicio | `inicio/presentation/tablero_hoy.dart` |

## Simulador visual
1. Toma o elige la foto.
2. Arrastra las 4 esquinas ámbar al borde del vidrio (sirve aunque la foto esté en perspectiva).
3. Elige el acabado: esmerilado, polarizado, espejo, templado claro o reflecta bronce; ajusta la intensidad.
4. Elige el color del aluminio: natural, negro, blanco o champagne.
5. Mantén presionada la foto para ver la original.
6. **Enviar al cliente** genera una imagen PNG y abre el menú de compartir.

## Medir con foto
1. Pega una referencia en el mismo plano del hueco: hoja carta (más precisa), tarjeta, flexómetro abierto a 50 cm u otro objeto.
2. Toma la foto de frente, a la altura del centro.
3. Marca 6 puntos: los 2 extremos de la referencia, el ancho y el alto. Pellizca para hacer zoom.
4. La app muestra la medida en cm y el margen de error estimado. Con más de 5 % sugiere repetir.
5. **Medir otro hueco** conserva la referencia; **Cotizar con N medidas** abre una cotización nueva con las medidas ya escritas (en cm).

Es una medida para cotizar rápido. La medida final para cortar se toma con flexómetro.

## Asistente de vidrio
Preguntas: espacio, prioridad (privacidad, seguridad, estética, sol, económico), tamaño de la pieza y si hay niños o paso frecuente. En baños, puertas, divisiones y barandales siempre recomienda templado o laminado. La recomendación se puede mandar al cliente.

## Mensajes rápidos
Se elige un cliente guardado (o se escribe nombre y teléfono) y una plantilla. El texto se llena con el primer nombre del cliente y el nombre del negocio, y se puede editar antes de enviarlo por WhatsApp. También se abre desde la ficha del cliente: **Mensaje rápido por WhatsApp**.

## Agenda de visitas
- Calendario del mes: los puntos ámbar marcan los días con visitas; abajo, las visitas del día y las próximas.
- **Agendar visita**: cliente guardado o escrito a mano, teléfono, dirección, día, hora, duración y notas. También desde la ficha del cliente.
- Recordatorios en el teléfono: una hora antes y a las 8:00 del mismo día (si la visita es después de las 9:30). Tocar el recordatorio abre la visita.
- En cada visita: confirmar por WhatsApp, llamar, cómo llegar, medir con foto, cotizar, marcar como realizada o cancelada, editar y eliminar.

## Seguimiento del trabajo
- En el detalle de cada cotización: línea de tiempo animada **Cotizado → Aprobado → En corte → En instalación → Terminado**.
- Empieza cuando la cotización se marca como **Aprobada**. **Pasar a: …** avanza una etapa y ofrece avisar al cliente por WhatsApp con un mensaje listo; el lápiz permite corregir la etapa.
- Al terminar ofrece mandar la guía de cuidados, acreditar puntos y subir el antes y después a la galería.
- **Trabajos en proceso** (Herramientas o Inicio) muestra todos los trabajos aprobados por etapa.

## Programa de puntos
| Regla | Valor |
|---|---|
| Compra | 1 punto por cada $20 (se acredita una sola vez por cotización aprobada) |
| Recomendación | 100 puntos |
| Canje | 1 punto = $1 de descuento, desde 100 puntos (solo administrador) |

- En la ficha del cliente aparece su saldo; al tocarlo: acreditar compras, sumar recomendación, canjear, ajuste manual (admin) y avisarle su saldo por WhatsApp.
- El descuento del canje se escribe en el campo **Descuento** de la cotización.
- Las reglas de Firestore validan que una compra se acredite una sola vez y por el monto exacto, y que solo el administrador canjee o ajuste.
- **Programa de puntos** (Herramientas) muestra el ranking de clientes.

## Portal del cliente, anticipos y firma
En el detalle de cada cotización, tarjeta **Con el cliente**:
- **Enviar enlace**: publica una página privada (`c.html?t=…`) con el detalle y total, el avance del trabajo y botones para aprobar o rechazar. Cuando el cliente responde, aparece aquí; con **Marcar la cotización como aprobada** se pasa a Aprobada. Al cambiar de etapa, la página se actualiza sola. **Desactivar** borra la página. Configuración inicial: ver [MEJORAS_FUTURAS.md](MEJORAS_FUTURAS.md).
- **Pedir anticipo**: WhatsApp con el monto (porcentaje configurable), la liga de pago y/o la CLABE (Herramientas › Cobros y anticipos). Si la cotización está aprobada, el portal muestra el botón **Pagar anticipo**.
- **Firma de conformidad**: el cliente firma con el dedo; la firma aparece en el detalle y sobre la línea "Acepto" del PDF.

## Optimizador de cortes
Ícono de cuadrícula en el detalle de la cotización. Elige el tamaño de hoja (180×260, 214×330, 250×360, 225×321 u otro), la separación entre cortes y si se pueden girar piezas. Agrupa por vidrio, dibuja cada hoja con sus piezas, da el aprovechamiento y el sobrante, avisa qué piezas no caben y manda el plan al taller.

## Inventario
Herramientas › Inventario. El administrador da de alta hojas, perfiles, herrajes e insumos con su mínimo; cualquier usuario suma o resta existencias (incremento atómico, sin pisarse entre teléfonos). Lo que está por agotarse aparece primero, en Inicio, y el camión arma el pedido al proveedor.

## Reportes
Ajustes › Reportes (solo administrador): cotizaciones, monto aprobado, tasa de aprobación, ticket promedio, gráfica de cotizado contra aprobado por mes, vidrios más vendidos (m² e importe), desempeño por empleado, motivos de rechazo y exportación a CSV para Excel.

## Pruebas
- `test/features/herramientas_test.dart`: asistente, guía de cuidados, plantillas y medidas.
- `test/features/agenda_trabajo_puntos_test.dart`: etapas del trabajo, recordatorios de visitas, calendario y puntos.
- `test/features/mejoras_test.dart`: optimizador de cortes (incluye 100 acomodos al azar sin traslapes), reportes y CSV, inventario, anticipos y portal.
