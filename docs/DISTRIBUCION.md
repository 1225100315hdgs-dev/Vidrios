# Distribuir Vidrio Presupuestos gratis

Basado en el *Manual para publicar y distribuir gratis aplicaciones Flutter*
(Unidad IV). **Ruta elegida: Huawei AppGallery** (tienda). Los pasos de la
tienda están en [APPGALLERY.md](APPGALLERY.md). El código vive en GitHub
(`tool\publicar_github.ps1`); el APK **no** se sube al repositorio.

| Opción | Estado en este proyecto |
|---|---|
| Huawei AppGallery | **Ruta principal** — [APPGALLERY.md](APPGALLERY.md) |
| GitHub (código) | Repositorio con README, commits por módulo y colaboradores |
| GitHub Releases (APK) | Alternativa para testers mientras AppGallery revisa |
| Firebase App Distribution | Posible: el proyecto Firebase `vidrio-presupuestos-hdgs` ya tiene la app Android registrada |
| Firebase Hosting | Se usa para las páginas legales (`public/`), no para la app |
| Flutter Web / GitHub Pages | No aplica: la app usa cámara, notificaciones y caché sin conexión de Android |
| Google Play / App Store | Con costo; no se usan |

## 1. Antes de compilar
- [x] Nombre visible: **Vidrio Presupuestos** (`AndroidManifest.xml`).
- [x] `applicationId`: `com.tunegocio.vidrio_presupuestos`, igual al registrado
      en Firebase. No cambiarlo después de distribuir.
- [x] Versión en `pubspec.yaml`: `1.0.0+1`. En cada entrega nueva súbela
      (`1.0.1+2`, `1.1.0+3`…) y anótala en [CHANGELOG.md](../CHANGELOG.md).
- [x] Ícono (`flutter_launcher_icons.yaml`) y splash (`flutter_native_splash.yaml`).
- [x] Permisos mínimos (ver [FICHA_DISTRIBUCION.md](FICHA_DISTRIBUCION.md)).
- [x] Aviso de privacidad, términos y eliminación de cuenta en `public/`.
- [x] `.gitignore` excluye `key.properties`, `*.jks`, `*.keystore`, `.env`, `*.apk`, `*.aab`.

## 2. Firma
La firma ya está en `android/app/build.gradle.kts`: si existe
`android/key.properties`, el APK de publicación se firma con tu llave; si no,
con la de depuración (solo para pruebas).

El script `tool\compilar_appgallery.ps1` crea la llave
(`%USERPROFILE%\vidrio-release.jks`) y `android\key.properties` la primera
vez. **Respalda ambos fuera del repositorio** (USB o nube privada): si pierdes
la llave, no podrás publicar actualizaciones de la misma app.

## 3. Compilar
En PowerShell, dentro de la carpeta del proyecto:
```
powershell -ExecutionPolicy Bypass -File tool\compilar_appgallery.ps1
```
Corre las pruebas, compila y deja `VidrioPresupuestos-1.0.0+1.apk` en el
Escritorio. A mano sería:
```
flutter test
flutter build apk --release
```
El APK queda en `build\app\outputs\flutter-apk\app-release.apk`.

Antes de distribuirlo, instálalo en un teléfono y comprueba que abre, que
deja registrarse y que guarda un presupuesto.

## 4. Subir el código a GitHub
```
powershell -ExecutionPolicy Bypass -File tool\publicar_github.ps1
```
Revisa que no se suban llaves ni APK (si encuentra uno, se detiene sin subir
nada), arma el historial en commits por módulo, crea el repositorio en tu
cuenta e invita a tus compañeros. Necesita git y GitHub CLI
(`winget install --id Git.Git -e` y `winget install --id GitHub.cli -e`).
Después cada integrante trabaja según [CONTRIBUTING.md](../CONTRIBUTING.md).

## 4b. Publicar en AppGallery
1. Cuenta verificada en HUAWEI Developers.
2. AppGallery Connect › Mis apps › Nueva app (Android, Teléfono, Español).
3. Llena la ficha con [FICHA_DISTRIBUCION.md](FICHA_DISTRIBUCION.md).
4. Sube `VidrioPresupuestos-1.0.0+1.apk` en Información de la versión › Paquete de software.
5. Envía a revisión y atiende las observaciones.
6. Al aprobarse, instala desde AppGallery en un teléfono y comprueba que funciona.

## 5. Instrucciones para quien instala
Desde la tienda: AppGallery › buscar "Vidrio Presupuestos" › Instalar.

Con el APK de prueba (mientras AppGallery revisa):
```
1. Abre en tu teléfono Android (7.0 o superior) el enlace que te dio el equipo.
2. Descarga el archivo VidrioPresupuestos-1.0.0+1.apk.
3. Ábrelo. Android te pedirá permitir la instalación desde tu navegador o
   administrador de archivos: acepta solo si el enlace te lo dio el equipo
   del proyecto.
4. Abre Vidrio Presupuestos. Puedes probarla en "Modo demostración" o crear
   tu cuenta.
5. Si al actualizar dice "La app no está instalada", desinstala la versión
   anterior (pasa cuando una versión se firmó con otra llave).
```

## 6. Firebase App Distribution (alternativa para testers)
1. Firebase Console › proyecto **vidrio-presupuestos-hdgs** › App Distribution › Comenzar.
2. Sube el APK firmado.
3. Agrega testers por correo o crea un grupo "pruebas".
4. Cada tester recibe un correo con la invitación y el enlace de descarga.
5. Al terminar las pruebas, quita a los testers que ya no participan.

## 7. Actualizar
1. Corrige y vuelve a probar.
2. Sube `version:` en `pubspec.yaml` (por ejemplo `1.0.1+2`).
3. Agrega la sección nueva en `CHANGELOG.md`.
4. Compila **con la misma llave**, sube el código (`tool\publicar_github.ps1`)
   y en AppGallery Connect crea la versión nueva con el APK.

## 8. Errores comunes
| Problema | Solución |
|---|---|
| `No matching client found for package name` | El `applicationId` no coincide con `google-services.json`. Deja `com.tunegocio.vidrio_presupuestos`. |
| `Keystore file not found` | Revisa la ruta `storeFile` en `android\key.properties` (usa `/`, no `\`). |
| El APK no se instala | Desinstala la versión anterior si se firmó con otra llave; revisa que el teléfono tenga Android 7.0 o superior. |
| "No se pudo completar la operación" al registrarse | Revisa que en Firebase Authentication esté activo Correo/contraseña y que las reglas estén publicadas (`firebase deploy --only firestore`). |
| No llegan notificaciones | Acepta el permiso de notificaciones. En Huawei sin Google solo funcionan los recordatorios locales. |
| Se subió una contraseña o llave a GitHub | Cámbiala (crea llave nueva si fue el `.jks` y aún no publicas), bórrala del historial con la guía de GitHub; no basta con un commit nuevo. |
