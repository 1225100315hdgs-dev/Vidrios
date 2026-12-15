# Mejoras: hechas y pendientes

## Hechas (gratis, en el plan Spark)
| Mejora | Dónde |
|---|---|
| Portal del cliente (web) | Detalle de la cotización › Con el cliente › Enviar enlace. Página `public/c.html` |
| Cobro de anticipos (alternativa gratuita a la pasarela) | Herramientas › Cobros y anticipos; detalle › Pedir anticipo; botón "Pagar anticipo" en el portal |
| Optimizador de cortes | Detalle de la cotización › ícono de cuadrícula |
| Inventario de hojas, perfiles y herrajes | Herramientas › Inventario; aviso en Inicio; se ofrece al pasar un trabajo a "En corte" |
| Reportes y CSV | Ajustes › Reportes (administrador) |
| Firma del cliente en la app | Detalle › Con el cliente › Firma de conformidad; sale en el PDF |

### Para activar el portal del cliente (una sola vez)
1. Firebase Console › proyecto **vidrio-presupuestos-hdgs** › Configuración del proyecto › Tus apps › **Agregar app › Web** (nombre "Portal", sin Hosting).
2. Copia `apiKey` y `appId` en `public/portal-config.js`.
3. Publica reglas y páginas: `firebase deploy --only firestore,hosting`.
4. En la app, abre una cotización › **Enviar enlace**.

## Pendientes (requieren pago, otra cuenta o equipo)
| Mejora | Por qué no se hizo | Alternativa que ya tiene la app |
|---|---|---|
| Pasarela de pago integrada (Mercado Pago/Stripe/Conekta con confirmación automática) | La confirmación del pago necesita un servidor (Cloud Functions = plan Blaze) y cuenta de negocio en el procesador | Liga de pago + CLABE por WhatsApp y en el portal |
| Avisos automáticos por WhatsApp | WhatsApp Business API es de pago y requiere verificación de Meta | Mensajes prellenados en cada etapa |
| Fotos en Cloud Storage | Requiere plan Blaze | Fotos comprimidas en Firestore |
| Migrar a Supabase | Cambiaría toda la base de datos y las reglas; no aporta funciones que hoy falten | Reportes y CSV en la app |
| Medición con ARCore | Necesita un plugin nativo y teléfonos con Google Play Services (no Huawei) | Medir con foto y referencia |
| Huawei Push Kit | El plugin no es compatible con la versión de Gradle del proyecto | Recordatorios locales (funcionan en Huawei) |
| Versión para iPhone | Requiere cuenta de Apple Developer (USD 99 al año) y una Mac | — |
