# Auditoría de seguridad · Vidrín Cotiza

Fecha de la revisión: 21 de diciembre de 2026 · Versión revisada: 1.0.2+3 (código en `main`).

Se revisaron: reglas de Firestore, inicio de sesión e invitaciones, IA (Firebase
AI Logic), App Check, la app Android (manifiesto, firma, respaldos), el portal
web del cliente (`public/c.html`), el hosting, las llaves de API y lo que hay
en el repositorio público.

**Resumen:** la base es sólida. Las reglas de Firestore separan bien cada
vidriería y cada rol, el dinero se valida en el servidor, el portal escapa todo
lo que muestra y los tokens se generan con `Random.secure()`. Se corrigieron 5
puntos en el código. Quedan 4 ajustes que se hacen en la consola de
Firebase/Google Cloud.

## Lo que ya estaba bien

- **Multi-negocio:** cada vidriería solo lee y escribe en `negocios/{suId}/`. Se
  exige correo verificado y cuenta activa (`miembroActivo`), y todo lo demás
  está bloqueado (`match /{document=**} → false`).
- **Roles:** el cliente solo ve SU ficha, SUS cotizaciones, pagos, firmas y
  seguimiento. No puede confirmar su propio pago ni editar cotizaciones. El
  costo de compra vive en `/privado`, solo para el administrador.
- **Dinero validado en el servidor:**
  - el pago debe coincidir con el total de la cotización aceptada;
  - la venta nace con `pagadoCentavos == 0`;
  - los puntos de una compra son exactamente `total / 2000` y solo una vez;
  - el folio sale del contador en la misma transacción.
- **Bitácora:** solo se agregan entradas, nadie las edita.
- **Portal del cliente:**
  - token de 24 caracteres con `Random.secure()` (≈ 140 bits);
  - solo se puede leer ESE documento, no listar;
  - se responde una sola vez;
  - todo el HTML pasa por `esc()`, el teléfono se reduce a dígitos y la liga
    de pago debe empezar con `https://`.
- **Contraseñas:** mínimo 8 caracteres con letras y números.
- **Permisos de Android mínimos:** sin cámara (usa la app de cámara), sin
  almacenamiento, sin ubicación ni contactos. Los receptores no están
  exportados.
- **Secretos fuera del repositorio:** `key.properties` y los `.jks` están en
  `.gitignore`. Las llaves de Firebase que sí están (`google-services.json`,
  `firebase_options.dart`, `portal-config.js`) son identificadores públicos
  por diseño. Las protegen las reglas, pero conviene restringirlas (ver C2).
- **IA:** la app usa `firebase_ai` 5.3.0, que **ya manda solo** el token de App
  Check y el de la sesión en cada petición. Así se puede activar la protección
  en la consola sin cambiar código.

## Corregido en el código (esta revisión)

| # | Riesgo | Antes | Ahora |
|---|---|---|---|
| 1 | **Historial falsificable** (medio) | Al aceptar o rechazar, un cliente (o cualquiera con permiso de cambiar el estado) podía reescribir todo el historial de la cotización. | Las reglas exigen que el historial crezca **exactamente una entrada**, que esa entrada diga el estado nuevo y que la hora sea la del servidor (`historialAgregaUno`). |
| 2 | **Códigos de invitación adivinables** (medio) | 6 caracteres (≈ 890 millones de combinaciones). Una invitación de administrador adivinada daría acceso total a la vidriería. | **8 caracteres** (≈ 850 mil millones). Los de 6 que ya se repartieron siguen sirviendo mientras vencen (7 días). |
| 3 | **Respaldos con datos de clientes** (medio) | Android respaldaba solo la app (caché de Firestore con nombres, teléfonos y direcciones de clientes) en la nube y al cambiar de teléfono. | `allowBackup="false"` + `data_extraction_rules.xml`: no se copia nada; al iniciar sesión en otro teléfono se descarga de nuevo. |
| 4 | **Tráfico sin cifrar** (bajo) | Dependía del valor por defecto. | `usesCleartextTraffic="false"` explícito. |
| 5 | **Cabeceras del sitio web** (bajo) | Sin cabeceras de seguridad. | `Referrer-Policy: no-referrer` (el enlace del portal no se filtra a otros sitios), `X-Frame-Options: DENY` (no se puede incrustar para engañar), `nosniff`, `Permissions-Policy` y HSTS. Además, `c.html` no se guarda en caché ni aparece en buscadores. |

Se agregaron pruebas para el formato de los códigos nuevos. Las reglas se
publican solas con `PREPARAR_APP.cmd` (`firebase deploy --only hosting,firestore`)
cuando pasan las pruebas.

## Pendiente en la consola (no es código)

| # | Qué hacer | Por qué | Dónde |
|---|---|---|---|
| C1 | **AI Logic → Configuración → «Modo de usuarios autenticados» → Aplicar.** | Hoy cualquiera que copie la llave del repositorio puede usar tu cuota gratis de Gemini. Con esto, solo usuarios con sesión iniciada en tu app pueden usarla. La app ya manda la sesión, así que no se rompe nada. | console.firebase.google.com → AI Logic |
| C2 | **Restringir las llaves de API.** La «Browser key» solo a los sitios `vidrio-presupuestos-hdgs.web.app` y `.firebaseapp.com`. La «Android key» a la app `com.tunegocio.vidrio_presupuestos` con la huella SHA-1 de tu llave de firma (y la de AppGallery si Huawei vuelve a firmar). | La «Android key» tiene «Ninguna» en restricciones de aplicación (revisado el 18/12/2026); la «Browser key» hay que revisarla igual. | Google Cloud → APIs y servicios → Credenciales |
| C3 | **Authentication → Configuración:** activar la protección contra enumeración de correos y poner la política de contraseñas en 8 caracteres con letras y números. | Impide averiguar qué correos tienen cuenta, y que alguien cree cuentas con contraseñas débiles fuera de la app. | Firebase → Authentication |
| C4 | **App Check:** dejarlo en «Supervisar» unos días y aplicarlo a Firestore y AI Logic **solo si** las métricas muestran casi todo verificado. | Bloquea peticiones que no vengan de tu app. Ojo: los teléfonos Huawei sin servicios de Google y algunos APK instalados desde Uptodown pueden no pasar Play Integrity. Por eso no se aplica a ciegas. | Firebase → App Check |

## Recomendaciones para después

- **R8 (minify) en la versión release:** reduce el tamaño y dificulta leer el
  APK. Hay que probarlo con calma porque puede requerir reglas de ProGuard para
  Firebase.
- **Firma obligatoria:** hoy, si falta `key.properties`, el release se firma con
  la llave de depuración. Conviene que la compilación falle en ese caso para
  nunca subir un APK con firma de depuración.
- **Límite de lecturas de invitaciones:** con el plan gratis no hay Cloud
  Functions para limitar intentos. Los 8 caracteres y el vencimiento de 7 días
  lo hacen impráctico.
- **Rotar la llave del repositorio** si alguna vez se publicó una llave con
  restricciones abiertas y se detecta abuso (en las métricas de Google Cloud).
