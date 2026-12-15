# Etapa 1 – Base

Proyecto creado, dependencias con versión exacta, estructura feature-first, tema claro/oscuro, rutas con protección por sesión y rol, Firebase con persistencia sin conexión y Splash.

> **Verificación pendiente en tu equipo.** El código se escribió y revisó a mano, pero en el entorno donde se generó no es posible descargar Flutter ni paquetes de pub.dev, así que **no se ejecutaron `flutter analyze` ni `flutter test`**. El paso 9 indica cómo correrlos; si algo no compila, envíame el mensaje de error y te regreso el archivo completo corregido.

---

## 1. Archivos de esta etapa

| Archivo | Qué hace |
|---|---|
| `pubspec.yaml` | Dependencias con versión exacta (tabla del paso 3). |
| `analysis_options.yaml` | Reglas de lint estrictas. |
| `lib/main.dart` | Punto de entrada con `ProviderScope` (Riverpod). |
| `lib/app.dart` | `MaterialApp.router`: tema claro/oscuro, español de México y router. |
| `lib/firebase_options.dart` | **Provisional**: lo reemplaza `flutterfire configure`. |
| `lib/core/config/entorno.dart` | Banderas `USE_EMULATOR` y `EMULATOR_HOST`, duración mínima del Splash. |
| `lib/core/firebase/firebase_inicializador.dart` | Inicializa Firebase, activa la caché sin conexión de Firestore y conecta los emuladores si se pide. |
| `lib/core/preferencias/preferencias.dart` | Arranque (Firebase + SharedPreferences) y modo de tema guardado en el teléfono. |
| `lib/core/sesion/sesion.dart` | Modelo de sesión, roles y `sesionProvider` (en esta etapa solo con Firebase Auth). |
| `lib/core/router/rutas.dart` | Todas las rutas, cuáles son públicas y cuáles solo para administrador. |
| `lib/core/router/redireccion.dart` | Regla de redirección: función pura, con pruebas unitarias. |
| `lib/core/router/app_router.dart` | go_router: Splash, login, estado de cuenta y menú inferior de 4 pestañas. |
| `lib/core/tema/app_colores.dart`, `app_tema.dart` | Paleta del ícono y tema Material 3 en un solo archivo. |
| `lib/core/widgets/logo_app.dart` | Motivo del ícono; si aún no copias el ícono, muestra uno provisional. |
| `lib/core/widgets/pantalla_pendiente.dart` | Indica qué etapa entrega cada pantalla (no simula funciones). |
| `lib/features/splash/…/splash_pantalla.dart` | Splash con error y botón **Reintentar** si Firebase falla. |
| `lib/features/auth/…/login_pantalla.dart` | Destino sin sesión (el formulario llega en la Etapa 2). |
| `lib/features/auth/…/estado_cuenta_pantalla.dart` | Correo sin verificar, cuenta sin negocio o desactivada; botón **Cerrar sesión**. |
| `lib/features/inicio/…/shell_principal.dart` | Menú inferior: Inicio, Presupuestos, Clientes, Más. |
| `lib/features/{inicio,presupuestos,clientes}/…` | Pestañas (su contenido llega en las etapas 8, 5 y 4). |
| `lib/features/mas/…/mas_pantalla.dart` | **Funciona ya**: tema Sistema/Claro/Oscuro y cerrar sesión. |
| `test/core/redireccion_test.dart` | Rutas protegidas por sesión y rol. |
| `test/core/app_tema_test.dart` | Colores de marca, contraste ≥ 4.5:1 y botones ≥ 48 dp. |
| `test/features/navegacion_test.dart` | Login, 4 pestañas, modo oscuro guardado y error de Firebase en el Splash. |
| `android/app/src/main/AndroidManifest.xml` | Nombre "Vidrio Presupuestos" y solo el permiso INTERNET. |
| `flutter_launcher_icons.yaml`, `flutter_native_splash.yaml` | Generación del ícono adaptativo/temático y del splash nativo #19376D. |
| `firestore.rules` | Base de datos **cerrada** hasta la Etapa 2. |
| `firestore.indexes.json`, `firebase.json` | Despliegue y emuladores (Auth 9099, Firestore 8080, UI 4000). |
| `assets/icon/LEEME.txt` | Dónde van los 4 archivos del ícono. |

---

## 2. Requisitos

- **Flutter 3.50 estable** (mínimo 3.47, por `material_ui`). Revisa con `flutter --version`; si es anterior, `flutter upgrade`.
- Android Studio con un emulador (API 34 o superior) o un teléfono con depuración USB.
- Node.js 20 o superior (Firebase CLI) y **JDK 21** (emuladores de Firebase).
- Cuenta de Google.

> **Material ahora es un paquete.** Desde Flutter 3.50, `package:flutter/material.dart` está deprecado y Material vive en el paquete `material_ui`. Todo el código importa `package:material_ui/material_ui.dart`. No mezcles ambos imports en un mismo archivo.

---

## 3. Crear el proyecto

```bash
flutter create --org com.tunegocio --project-name vidrio_presupuestos --platforms android,ios vidrio_presupuestos
cd vidrio_presupuestos
```

Copia encima los archivos de esta etapa (respetando las rutas) y **borra `test/widget_test.dart`** (usa la clase `MyApp`, que no existe).

Dependencias (ya están en `pubspec.yaml`):

| Paquete | Versión | Para qué |
|---|---|---|
| material_ui | 1.13.0 | Widgets Material 3 y traducciones al español |
| flutter_riverpod | 3.5.0 | Estado |
| go_router | 18.2.0 | Navegación con rutas protegidas |
| firebase_core | 5.2.0 | Núcleo de Firebase |
| firebase_auth | 7.1.0 | Inicio de sesión con correo y contraseña |
| cloud_firestore | 7.2.0 | Base de datos con caché sin conexión |
| shared_preferences | 2.5.6 | Preferencias locales (tema) |
| flutter_lints (dev) | 6.0.0 | Lint |
| flutter_launcher_icons (dev) | 0.14.4 | Ícono adaptativo y temático |
| flutter_native_splash (dev) | 2.4.8 | Splash nativo |

Los demás paquetes (pdf, printing, share_plus, url_launcher, fl_chart, intl, uuid, image_picker, signature, mobile_scanner, flutter_local_notifications, speech_to_text) se agregan, con su justificación, en la etapa que los usa, para no cargar dependencias sin uso.

```bash
flutter pub get
```

---

## 4. Android: identificador y versiones del SDK

Abre `android/app/build.gradle.kts` (lo generó `flutter create`; su estructura cambia entre versiones de Flutter, así que **solo modifica estas líneas** dentro de `android { defaultConfig { … } }`):

```kotlin
defaultConfig {
    applicationId = "com.tunegocio.vidriopresupuestos"   // definitivo: no se cambia tras publicar
    minSdk = 24        // exigido por Firebase (BoM 35)
    targetSdk = 36     // Android 16, exigido por Google Play desde el 31-ago-2026
    versionCode = flutter.versionCode
    versionName = flutter.versionName
}
```

Y en el mismo bloque `android { … }`: `compileSdk = 36`.

`namespace` puede quedarse como lo dejó `flutter create` (`com.tunegocio.vidrio_presupuestos`): solo afecta al código Kotlin, no al identificador de la tienda.

Reemplaza `android/app/src/main/AndroidManifest.xml` por el de esta etapa.

---

## 5. Firebase paso a paso

### 5.1 Plan

El plan **gratuito (Spark)** alcanza para Authentication, Firestore y Hosting, que son lo que usa la app.

**Aviso (regla 5):** Cloud Storage y Cloud Functions hoy exigen el plan **Blaze** (pago por uso, con tarjeta). Alternativas que funcionan en Spark y se aplicarán en sus etapas:
- **Logotipo:** comprimido y guardado en Firestore como Base64 (máximo 200 KB).
- **Fotos del lugar** (Etapa 5): comprimidas y guardadas solo en el teléfono, o en Base64 pequeño. Te pediré confirmar la opción en esa etapa.
- **Borrar la cuenta y todo el negocio** (Etapa 2): se hace desde la app, sin Functions.

### 5.2 Consola

1. <https://console.firebase.google.com> → **Crear un proyecto** → nombre `vidrio-presupuestos`. Analytics es opcional.
2. **Authentication** → Comenzar → Método de acceso → habilita **Correo electrónico/contraseña**.
3. **Firestore Database** → Crear base de datos → **modo de producción** → ubicación cercana (por ejemplo `northamerica-south1`, México, si aparece; si no, `us-central1`). **La ubicación no se puede cambiar después.**

### 5.3 FlutterFire CLI

```bash
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --project=<ID_DEL_PROYECTO> --platforms=android,ios --android-package-name=com.tunegocio.vidriopresupuestos
```

Esto reemplaza `lib/firebase_options.dart`, crea `android/app/google-services.json` y agrega el plugin de Google Services a Gradle. Si `flutterfire` no se reconoce, agrega al PATH `~/.pub-cache/bin` (macOS/Linux) o `%LOCALAPPDATA%\Pub\Cache\bin` (Windows).

### 5.4 Huellas SHA-1 y SHA-256 (debug)

```bash
cd android
./gradlew signingReport        # en Windows: gradlew signingReport
cd ..
```

Copia SHA1 y SHA-256 de la variante `debug` y pégalos en Consola → ⚙ Configuración del proyecto → Tus apps → Android → **Agregar huella digital**. Las huellas de la llave de subida y de Play App Signing se agregan en las Etapas 10 y 12.

### 5.5 Publicar las reglas (base de datos cerrada)

```bash
firebase use --add            # elige tu proyecto
firebase deploy --only firestore
```

---

## 6. Ícono y splash nativo

1. Copia en `assets/icon/` los archivos ya diseñados: `icon.png` (1024 × 1024), `icon_foreground.png`, `icon_background.png`, `icon_monochrome.png`.
2. Genera:

```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

Mientras no copies los archivos, la app usa el ícono predeterminado de Flutter y el Splash muestra un ícono de ventana provisional (no falla).

---

## 7. Estructura del proyecto (completa al final)

```
lib/
├── main.dart, app.dart, firebase_options.dart          (Etapa 1)
├── core/
│   ├── config/  firebase/  preferencias/  router/  sesion/  tema/  widgets/   (Etapa 1)
│   ├── calculos/      motor de cálculo en Dart puro, centavos, optimizadores   (Etapa 3)
│   ├── errores/       fallos tipados y mensajes en español                      (Etapa 2)
│   └── utilidades/    formatos de moneda, importe en letra, validadores         (Etapa 3)
└── features/
    ├── splash/        presentation                                             (Etapa 1)
    ├── auth/          data · domain · presentation (login, registro, invitación,
    │                  usuarios, mi cuenta, eliminar cuenta)                    (Etapa 2)
    ├── clientes/      data · domain · presentation                             (Etapa 4)
    ├── catalogo/      materiales, accesorios, kits, historial de precios        (Etapa 4)
    ├── presupuestos/  flujo de 4 pasos, plantillas, croquis, autoguardado       (Etapa 5)
    ├── documentos/    vista previa, PDF, QR, firma, hoja de taller              (Etapa 6)
    ├── ventas/        conversión, pagos, producción, agenda                     (Etapa 7)
    ├── inicio/        dashboard                                                 (Etapas 1 y 8)
    ├── reportes/      reportes y CSV                                            (Etapa 8)
    ├── configuracion/ negocio, onboarding, bitácora                             (Etapa 9)
    └── mas/           menú de opciones                                          (Etapa 1 en adelante)
```

---

## 8. Cómo funciona la navegación

```
Abrir app → splash nativo (#19376D) → Splash de Flutter (arranque)
  ├─ falla Firebase   → mensaje + "Reintentar"
  ├─ sin sesión       → /login (público; también /registro, /invitacion, /recuperar)
  ├─ correo sin verificar / sin negocio / inactivo → /estado-cuenta
  └─ sesión activa    → /inicio  [Inicio | Presupuestos | Clientes | Más]
                         rutas /mas/catalogo/editar, /mas/reportes, /mas/configuracion,
                         /mas/usuarios, /mas/bitacora y /onboarding: solo administrador
```

La protección vive en `redireccion.dart` y se repetirá en `firestore.rules` (Etapa 2): ocultar una pantalla no basta.

---

## 9. Ejecutar y probar

```bash
flutter pub get
flutter analyze      # debe terminar sin errores
flutter test         # test/core y test/features
flutter run
```

Con el emulador local de Firebase (sin tocar tu proyecto real):

```bash
firebase emulators:start                       # en otra terminal
flutter run --dart-define=USE_EMULATOR=true
# teléfono físico: agrega --dart-define=EMULATOR_HOST=<IP de tu computadora>
```

---

## 10. Cómo comprobar que funciona

- [ ] `flutter analyze` sin errores y `flutter test` con todas las pruebas en verde: redirección por sesión y rol, contraste de colores, botones ≥ 48 dp, 4 pestañas, modo oscuro guardado y error de Firebase en el Splash.
- [ ] **Antes** de `flutterfire configure`: la app abre el Splash y muestra "Falta la configuración de Firebase" con el botón **Reintentar**.
- [ ] **Después** de `flutterfire configure`: splash nativo azul (si ya generaste el splash), Splash de Flutter durante ~1 s y luego la pantalla **Iniciar sesión** con la nota "Se entrega en la Etapa 2".
- [ ] En la consola de Firestore → Reglas, aparece la regla cerrada (`allow read, write: if false`).
- [ ] El nombre bajo el ícono del teléfono es **Vidrio Presupuestos**.
- [ ] Modo avión antes de abrir la app (con Firebase configurado): el Splash pasa igual, porque Firebase se inicializa sin red.

La pantalla con las 4 pestañas y el selector de tema solo se alcanza con una sesión activa, y eso necesita el login de la Etapa 2. En esta etapa se comprueban con `test/features/navegacion_test.dart`.

---

## 11. Errores comunes de esta etapa

| Error | Solución |
|---|---|
| `Because vidrio_presupuestos requires SDK version ^3.13.0…` | Flutter es anterior a 3.47: `flutter upgrade`. |
| `version solving failed` | Ejecuta `flutter pub upgrade` y envíame el mensaje si persiste: ajusto las versiones exactas. |
| `The argument type 'Color' can't be assigned…` o `ambiguous_import` | Algún archivo importa `package:flutter/material.dart` junto con `material_ui`; deja solo `material_ui`. |
| `uses-sdk:minSdkVersion 21 cannot be smaller than version 24` | Paso 4: `minSdk = 24`. |
| `File google-services.json is missing` | Ejecuta `flutterfire configure` (paso 5.3) desde la raíz del proyecto. |
| `flutterfire: command not found` | Agrega `pub-cache/bin` al PATH (paso 5.3). |
| Gradle: `Unsupported class file major version` o JDK | `flutter config --jdk-dir "<ruta al JDK 21 o al jbr de Android Studio>"`. |
| Multidex | No se necesita: con minSdk 24, Android maneja multidex de forma nativa. |
| Splash con ícono provisional | Copia los archivos del ícono (paso 6). |
| `[cloud_firestore/permission-denied]` | Es lo esperado en esta etapa: la base está cerrada hasta la Etapa 2. |
