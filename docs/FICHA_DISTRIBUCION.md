# Ficha de distribución — Vidrín Cotiza

> Nombre anterior: Vidrio Presupuestos (así aparece en Uptodown y AppGallery hasta subir la versión 1.0.3).

Sirve para AppGallery Connect y para la entrega de la
Unidad IV. Describe **solo funciones que la app ya tiene**.

| Campo | Contenido |
|---|---|
| Título | Vidrín Cotiza |
| Versión | 1.0.2 (compilación 3) |
| Identificador | `com.tunegocio.vidrio_presupuestos` |
| Plataforma | Android 7.0 (API 24) o superior |
| Categoría | Negocios (alternativa: Herramientas) |
| Precio | Gratis, sin anuncios ni compras dentro de la app |
| Clasificación de contenido | Apta para todo público: sin violencia, sin contenido para adultos, sin compras |
| Idioma | Español (México) |
| Política de privacidad | https://vidrio-presupuestos-hdgs.web.app/privacidad.html |
| Eliminar cuenta | En la app: Más › Mi cuenta › Eliminar mi cuenta · Web: https://vidrio-presupuestos-hdgs.web.app/eliminar-cuenta.html |
| Contacto | 1225100315.hdgs@gmail.com · 418 126 5614 |

## Descripción corta (80 caracteres o menos)
```
Cotiza vidrios en una sola pantalla y manda el presupuesto por WhatsApp.
```

## Nota para el revisor (Huawei)
```
Cuenta de prueba (administrador): correo ___ / contraseña ___
Cuenta de prueba (cliente): correo ___ / contraseña ___
Ambas con el correo verificado y datos de ejemplo.

Administrador: Inicio > Nueva cotización > escribir tipo, precio y medidas > Agregar > Revisar > Guardar > Vista previa (PDF).
Cliente: entra directo a "Cotizaciones" > abrir una > Aceptar / Rechazar; pestañas Mis trabajos, Catálogo y Puntos.
Sin pasarela de pago: el cliente paga con la liga o transferencia de la vidriería y el administrador confirma en la app.
Eliminar cuenta: Ajustes > Mi cuenta > Eliminar mi cuenta (cliente: icono de cuenta arriba a la derecha).
En teléfonos sin servicios de Google (HMS), el asistente con IA (Vidrín, incluido dictar cotizaciones) y las notificaciones push pueden no estar disponibles; la app lo indica con un mensaje y todo lo demás funciona.
```

## Descripción completa
```
Vidrín Cotiza ayuda a vidrierías y talleres de aluminio a cotizar rápido y con precios exactos, para que el cliente no espere.

• Cotización en una sola pantalla: elige el vidrio, escribe varias medidas a la vez y ve el total al momento.
• Cotiza con tu voz: dicta cliente, medidas y vidrio, y Vidrín arma la cotización por ti.
• Lo agregado siempre a la vista: edita, duplica o quita piezas con un toque (y deshaz si te equivocas).
• Medidas en centímetros, metros, milímetros o pulgadas (también fracciones como 47 1/2").
• Foto de la hoja de medidas del cliente guardada en el presupuesto, por si hay reclamaciones.
• Precio por metro cuadrado editable, redondeo de medidas configurable, pulido, perforaciones, descuento e IVA.
• Resumen antes de enviar y precios congelados: el presupuesto no cambia aunque después actualices el catálogo.
• PDF para compartir por WhatsApp o correo.
• Lista de cortes para el taller, sin precios.
• Plantillas de trabajos: ventanas, canceles, puertas, espejos y más.
• Catálogo de vidrios y accesorios con favoritos.
• Recordatorios de seguimiento y aviso cuando un presupuesto está por vencer.
• Seguimiento del trabajo: Cotizado, Aprobado, En corte, En instalación y Terminado, con aviso al cliente por WhatsApp.
• Agenda de visitas para tomar medidas, con recordatorio una hora antes.
• Programa de puntos para premiar compras y recomendaciones de tus clientes.
• Simulador visual: muestra al cliente cómo se vería su ventana con esmerilado, polarizado, espejo o templado.
• Medición aproximada con foto y asistente que recomienda el vidrio ideal.
• Inteligencia artificial: lee la hoja de medidas del cliente con una foto, responde dudas con tus precios, mejora tus mensajes y analiza tus ventas.
• App para tus clientes: invítalos con un código y ven solo sus cotizaciones, las aceptan o rechazan, firman en el teléfono, siguen el avance de su trabajo, consultan tu catálogo y sus puntos.
• Cobro sin comisiones: el cliente paga el anticipo o el total con tu liga de pago o por transferencia, avisa "Ya pagué" y tú lo confirmas; elige si pasa a recoger o quiere instalación.
• Metas de ventas con racha, niveles y premios: gana colores para la app, accesorios para Vidrín y un trofeo cada mes que cumples tu meta.
• Galería de trabajos terminados y gráfica de ventas.
• Funciona sin internet y sube los cambios al volver la conexión.
• Modo demostración para probarla sin crear cuenta.
```

## Capturas (de 3 a 5, verticales, de la app real)
Tómalas en el teléfono con datos de ejemplo, **sin nombres ni teléfonos de
clientes reales**:

1. Inicio con el botón "Nueva cotización".
2. Cotización en una pantalla con dos o tres medidas capturadas.
3. Resumen antes de enviar.
4. Detalle del presupuesto con la lista de cortes abierta.
5. App del cliente: su cotización con "Aceptar" o la tarjeta de pago.

Ícono para la tienda: `docs/appgallery/icono_appgallery_216.png` (216 × 216).
Fuente del ícono de la app: `assets/icon/` (512 × 512).

## Nota de privacidad (resumen para la ficha)
La app guarda en Google Firebase la cuenta del usuario (nombre y correo) y la
información que el negocio captura: clientes (nombre, teléfono, correo,
dirección), visitas agendadas, puntos de los clientes, catálogo, presupuestos,
firmas de conformidad, avisos de pago (monto, método y referencia que escribe
el cliente; la app no procesa tarjetas ni guarda datos bancarios del cliente),
la liga de pago y CLABE del negocio, y las fotos que el usuario decide tomar
(hoja de medidas, trabajos, logotipo). No usa ubicación, no lee los contactos
del teléfono, no tiene anuncios ni comparte datos con terceros para
publicidad. Las funciones de IA envían a Gemini (Google) solo lo que el
usuario pide procesar y no se guarda. El usuario puede eliminar su cuenta y sus datos desde la app.

### Permisos y para qué se usan
| Permiso | Para qué |
|---|---|
| Internet | Sincronizar con Firebase |
| Notificaciones | Recordatorios de seguimiento y avisos del negocio |
| Iniciar al encender | Volver a programar los recordatorios después de reiniciar el teléfono |
| Vibración | Vibrar con los recordatorios |
| Cámara / galería | Solo cuando el usuario toca "Tomar foto"; lo pide el sistema en ese momento |
| Micrófono | Solo mientras el usuario dicta una cotización con "Cotiza con tu voz"; el audio se borra al terminar |
