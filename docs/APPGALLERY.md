# Publicar Vidrio Presupuestos en Huawei AppGallery

Firebase Authentication y Cloud Firestore funcionan en teléfonos Huawei sin
Google Play Services, así que no hace falta cambiar a servicios de Huawei.
Todo esto se hace con el plan gratuito de Firebase (Spark).

## Atajo: un solo script (Windows)
En PowerShell, dentro de la carpeta del proyecto:
```
powershell -ExecutionPolicy Bypass -File tool\compilar_appgallery.ps1
```
Hace los pasos 4 a 7 de esta guía (íconos, Firebase, llave, firma, pruebas y
APK) y deja el APK firmado en tu Escritorio. Solo te pregunta el
una contraseña para la llave (el applicationId lo toma de Firebase). Necesita Flutter, Android
Studio (por `keytool`) y Firebase CLI con `firebase login` hecho.

## 1. Cuenta de desarrollador
1. Crea tu HUAWEI ID en https://developer.huawei.com y completa la
   verificación de identidad como **desarrollador individual**.
2. Entra a **AppGallery Connect**.

## 2. Datos que debes llenar en el proyecto
| Archivo | Qué cambiar |
|---|---|
| `lib/core/config/datos_legales.dart` | Responsable, domicilio, correo de contacto y URL del aviso |
| `public/privacidad.html`, `terminos.html`, `eliminar-cuenta.html` | Los mismos `[COMPLETAR]` |
| `android/app/build.gradle.kts` | `applicationId` = `com.tunegocio.vidrio_presupuestos` (igual al de Firebase; no cambiarlo) |
| `pubspec.yaml` | `version: 1.0.0+1` (súbelo en cada actualización: 1.0.1+2, …) |

Busca pendientes con: `grep -rn "COMPLETAR" lib public`

## 3. Publicar el aviso de privacidad (gratis, Firebase Hosting)
```bash
firebase deploy --only hosting
```
Quedan en `https://TU-PROYECTO.web.app/privacidad.html`,
`/terminos.html` y `/eliminar-cuenta.html`. Copia la primera en
`DatosLegales.urlPrivacidad`.

## 4. Íconos
```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```
Para la tienda usa `docs/appgallery/icono_appgallery_216.png` (216 × 216).

## 5. Llave de firma (una sola vez; guárdala en un lugar seguro)
```bash
keytool -genkey -v -keystore ~/vidrio-release.jks -keyalg RSA -keysize 2048 \
  -validity 10000 -alias vidrio
```
Copia `android/key.properties.example` como `android/key.properties` y llénalo.
Agrega al `.gitignore`:
```
android/key.properties
*.jks
```
Si pierdes la llave no podrás publicar actualizaciones de la misma app.

## 6. Firmar en `android/app/build.gradle.kts`
Ya está configurado: si existe `android/key.properties`, el APK de
publicación se firma con tu llave; si no, con la de depuración (solo pruebas).

## 7. Compilar
```bash
flutter clean
flutter test
flutter build apk --release
```
El archivo queda en `build/app/outputs/flutter-apk/app-release.apk`.
Instálalo en un teléfono (de preferencia Huawei sin Google) y prueba:
registro, verificación de correo, presupuesto con plantilla, PDF y WhatsApp.

## 8. Crear la app en AppGallery Connect
**Mis apps → Nueva app**: tipo APK, dispositivo Teléfono, idioma
Español (Latinoamérica), categoría **Aplicación › Negocios** (o
Herramientas). Después, en **Información de la versión**:

| Campo | Qué poner |
|---|---|
| Nombre | Vidrio Presupuestos |
| Breve descripción | Cotiza vidrios en una sola pantalla y manda el presupuesto por WhatsApp. |
| Descripción completa | Ver abajo |
| Ícono | `docs/appgallery/icono_appgallery_216.png` |
| Capturas | De 3 a 5 capturas verticales reales: Inicio, plantilla, presupuesto, PDF, clientes |
| Países | México (y los que quieras) |
| Paquete | Sube `app-release.apk` |
| Precio | Gratis |
| Clasificación de contenido | Responde el cuestionario: sin violencia, sin compras, sin anuncios |
| Política de privacidad | Tu URL de Firebase Hosting |
| Etiquetas de privacidad | Ver abajo |
| Información para el revisor | Ver abajo |

### Descripción completa
Usa la de [FICHA_DISTRIBUCION.md](FICHA_DISTRIBUCION.md): describe solo
funciones que la app ya tiene.

### Etiquetas de privacidad (qué datos recaba la app)
- **Información personal:** nombre y correo (cuenta del usuario) — para la
  cuenta y el funcionamiento de la app; obligatorio.
- **Contactos de terceros capturados a mano:** nombre, teléfono, correo y
  dirección de los clientes del negocio — para elaborar presupuestos.
- **No** recaba ubicación, contactos del teléfono, fotos (salvo el logotipo que
  el administrador elige), identificadores publicitarios ni datos de pago.
- Proveedor externo: Google Firebase (Authentication y Cloud Firestore).

### Información para el revisor
Crea una vidriería de prueba con catálogo de ejemplo y escribe:
```
Cuenta de prueba (administrador): correo ___ / contraseña ___
La cuenta ya tiene el correo verificado y un catálogo de ejemplo.
Para probar: Presupuestos > Nuevo > elegir cliente > Usar plantilla > Ventana corrediza > Agregar > Siguiente hasta Revisar > Guardar y ver PDF.
Eliminar cuenta: Ajustes > Mi cuenta > Eliminar mi cuenta.
```

## 9. Enviar a revisión
Pulsa **Enviar**. La revisión puede tardar varios días; si la rechazan, el
correo dice el motivo. Los más comunes: aviso de privacidad con datos
incompletos, capturas que no son de la app, o que la app falle al
registrarse.

## Lista final
- [ ] Sin `[COMPLETAR]` en `lib/` ni en `public/`
- [ ] Aviso publicado en Firebase Hosting y la URL en la app
- [ ] `applicationId` definitivo
- [ ] Reglas e índices publicados: `firebase deploy --only firestore`
- [ ] `flutter test` en verde
- [ ] APK firmado y probado en un teléfono real
- [ ] Ícono 216 × 216 y de 3 a 5 capturas reales
- [ ] Cuenta de prueba para el revisor
