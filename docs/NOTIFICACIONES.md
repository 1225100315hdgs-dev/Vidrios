# Notificaciones

## 1. Recordatorios automáticos (gratis, sin servidor)

El teléfono programa solo estos avisos para cada cotización **pendiente o
enviada**:

| Cuándo | Aviso |
|---|---|
| 2 días después de hacerla, 10:00 | "¿Ya respondió Ana?" (o "Cotización sin enviar") |
| Un día antes de que venza, 10:00 | "Vence mañana: VP-0012" |

- Al tocar el aviso se abre esa cotización.
- Si la cotización se acepta, se rechaza, se vence o se borra, su aviso se
  cancela solo.
- Funcionan sin internet y siguen después de reiniciar el teléfono.
- Se encienden o apagan en **Ajustes > Notificaciones**. Ahí también está
  "Probar notificación".
- Son "inexactos": pueden llegar unos minutos después de las 10:00 (así no se
  pide el permiso especial de alarmas exactas).

## 2. Notificaciones push (Firebase Cloud Messaging)

Cada teléfono con la app se suscribe a dos temas:

- `todos`: todos los teléfonos con la app.
- `negocio_<id del negocio>`: solo los de esa vidriería.

**Enviar una push (gratis, plan Spark):**

1. Consola de Firebase > proyecto **vidrio-presupuestos-hdgs** > **Messaging** (Interactuar >
   Messaging) > **Nueva campaña** > **Notificaciones**.
2. Escribe título y texto > **Siguiente**.
3. Destino: **Tema** y escribe `todos` (o `negocio_<id>`).
4. **Revisar** > **Publicar**.

Para que al tocarla se abra una cotización, en "Opciones adicionales >
Datos personalizados" agrega la clave `presupuestoId` con el id del documento
de la cotización.

**Push automáticas desde un servidor** (por ejemplo, avisar cuando un cliente
acepta): requieren Cloud Functions, que solo está en el plan **Blaze** (de
pago por uso). La alternativa gratuita son los recordatorios locales del
punto 1, que ya cubren el seguimiento y los vencimientos.

## Archivos

- `lib/core/notificaciones/notificaciones.dart`: inicialización, permisos,
  push, programación y prueba.
- `lib/core/notificaciones/recordatorios.dart`: qué avisos tocan (probado en
  `test/core/recordatorios_test.dart`).
- `lib/core/notificaciones/ajustes_notificaciones.dart`: interruptor de Ajustes.
- `lib/features/inicio/presentation/shell_principal.dart`: pide permiso la
  primera vez, suscribe, reprograma y abre la cotización al tocar.
- Android: permisos y receptores en `AndroidManifest.xml`; desugaring y
  minSdk 24 en `android/app/build.gradle.kts`.
