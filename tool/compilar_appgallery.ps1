<#
  Vidrio Presupuestos: prepara y compila el APK firmado para AppGallery.
  Uso (PowerShell, en la carpeta del proyecto):
      powershell -ExecutionPolicy Bypass -File tool\compilar_appgallery.ps1
  Lo que hace, en orden (se puede volver a correr; salta lo que ya está):
    1. Revisa que existan flutter, dart, keytool y firebase.
    2. Crea la carpeta android/ si no existe (flutter create) sin tocar lib/.
    3. flutter pub get, íconos y splash.
    4. flutterfire configure (si falta lib/firebase_options.dart real).
    5. Crea la llave de firma y android/key.properties (te pide contraseña).
    6. Agrega la firma a android/app/build.gradle.kts y fija minSdk/targetSdk.
    7. flutter test y flutter build apk --release.
    8. Copia el APK al Escritorio como VidrioPresupuestos-<versión>.apk
#>
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)

function Paso($n, $t) { Write-Host "`n[$n] $t" -ForegroundColor Cyan }
function Falta($cmd, $ayuda) {
  if (-not (Get-Command $cmd -ErrorAction SilentlyContinue)) {
    Write-Host "No encuentro '$cmd'. $ayuda" -ForegroundColor Red; exit 1
  }
}

Paso 1 'Herramientas'
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  foreach ($c in @('C:\flutter\bin', 'C:\src\flutter\bin', "$HOME\flutter\bin",
                   "$HOME\dev\flutter\bin", "$env:LOCALAPPDATA\flutter\bin")) {
    if (Test-Path (Join-Path $c 'flutter.bat')) { $env:Path = "$c;$env:Path"; break }
  }
}
Falta flutter 'Instala Flutter: https://docs.flutter.dev/get-started/install/windows'
if (-not (Get-Command keytool -ErrorAction SilentlyContinue)) {
  # keytool viene con Android Studio; se busca en las rutas de siempre.
  foreach ($c in @("$env:ProgramFiles\Android\Android Studio\jbr\bin",
                   "$env:LOCALAPPDATA\Programs\Android Studio\jbr\bin",
                   "$env:ProgramFiles\Android\Android Studio\jre\bin")) {
    if (Test-Path (Join-Path $c 'keytool.exe')) { $env:Path = "$c;$env:Path"; break }
  }
}
Falta keytool 'Viene con Android Studio (jbr\bin). Agrega esa carpeta al PATH.'
# Firebase CLI es opcional: solo se usa al final para publicar el sitio.
$hayFirebase = [bool](Get-Command firebase -ErrorAction SilentlyContinue)

# Debe ser el mismo paquete registrado en Firebase (android/app/google-services.json);
# si no coincide, la compilación falla con "No matching client found".
$appId = 'com.tunegocio.vidrio_presupuestos'
$gs = 'android\app\google-services.json'
if (Test-Path $gs) {
  $m = Select-String -Path $gs -Pattern '"package_name":\s*"([^"]+)"' | Select-Object -First 1
  if ($m) { $appId = $m.Matches[0].Groups[1].Value }
}
Write-Host "applicationId: $appId (el registrado en Firebase)"
$org = $appId.Substring(0, $appId.LastIndexOf('.'))

Paso 2 'Proyecto Android'
if (-not (Test-Path 'android\app\build.gradle.kts')) {
  $manifest = Get-Content 'android\app\src\main\AndroidManifest.xml' -Raw
  flutter create --platforms=android --org $org --project-name vidrio_presupuestos .
  # flutter create no sobrescribe lib/, pero sí el manifiesto: se restaura el nuestro.
  Set-Content 'android\app\src\main\AndroidManifest.xml' $manifest -NoNewline
  # flutter create agrega una prueba de ejemplo (MyApp) que no aplica.
  if ((Test-Path 'test\widget_test.dart') -and
      ((Get-Content 'test\widget_test.dart' -Raw) -match 'MyApp')) {
    Remove-Item 'test\widget_test.dart'
  }
}

Paso 3 'Dependencias, íconos y splash'
flutter pub get
dart run flutter_launcher_icons
dart run flutter_native_splash:create

Paso 4 'Firebase'
if (-not (Test-Path 'lib\firebase_options.dart')) {
  if (-not (Get-Command flutterfire -ErrorAction SilentlyContinue)) {
    dart pub global activate flutterfire_cli
  }
  flutterfire configure --platforms=android --android-package-name=$appId
}

Paso 5 'Llave de firma'
$jks = Join-Path $HOME 'vidrio-release.jks'
if (-not (Test-Path 'android\key.properties')) {
  $pass = Read-Host 'Contraseña para la llave (mínimo 6 caracteres; GUÁRDALA)' -AsSecureString
  $plano = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
    [Runtime.InteropServices.Marshal]::SecureStringToBSTR($pass))
  if (-not (Test-Path $jks)) {
    keytool -genkey -v -keystore $jks -keyalg RSA -keysize 2048 -validity 10000 `
      -alias vidrio -storepass $plano -keypass $plano `
      -dname "CN=Vidrio Presupuestos, OU=App, O=Vidrio Presupuestos, L=Dolores Hidalgo, S=Guanajuato, C=MX"
  }
  @"
storePassword=$plano
keyPassword=$plano
keyAlias=vidrio
storeFile=$($jks -replace '\\','/')
"@ | Set-Content 'android\key.properties'
  if (-not (Select-String -Path .gitignore -Pattern 'key.properties' -Quiet -ErrorAction SilentlyContinue)) {
    Add-Content .gitignore "`nandroid/key.properties`n*.jks"
  }
  Write-Host "Llave en $jks. Respáldala: sin ella no podrás actualizar la app." -ForegroundColor Yellow
}

Paso 6 'Firma en build.gradle.kts'
$g = 'android\app\build.gradle.kts'
$t = Get-Content $g -Raw
if ($t -notmatch 'propiedadesLlave') {
  $cabecera = @"
import java.io.FileInputStream
import java.util.Properties

val propiedadesLlave = Properties().apply {
    val archivo = rootProject.file("key.properties")
    if (archivo.exists()) load(FileInputStream(archivo))
}

"@
  $firma = @"
    signingConfigs {
        create("release") {
            keyAlias = propiedadesLlave["keyAlias"] as String?
            keyPassword = propiedadesLlave["keyPassword"] as String?
            storeFile = (propiedadesLlave["storeFile"] as String?)?.let { file(it) }
            storePassword = propiedadesLlave["storePassword"] as String?
        }
    }

    buildTypes {
"@
  $t = $cabecera + $t
  $t = $t -replace '(?m)^\s*buildTypes \{', $firma
  $t = $t -replace 'signingConfig = signingConfigs\.getByName\("debug"\)', 'signingConfig = signingConfigs.getByName("release")'
}
$t = $t -replace 'compileSdk = [^\r\n]+', 'compileSdk = 37'
$t = $t -replace 'minSdk = [^\r\n]+', 'minSdk = 24'
$t = $t -replace 'targetSdk = [^\r\n]+', 'targetSdk = 36'
$t = $t -replace 'applicationId = "[^"]+"', "applicationId = `"$appId`""
Set-Content $g $t -NoNewline

Paso 7 'Pruebas y compilación'
# La salida completa queda en tool\pruebas.txt y tool\compilacion.txt.
$ErrorActionPreference = 'Continue'
cmd /c "flutter test --no-pub -r expanded > tool\pruebas.txt 2>&1"
$codigo = $LASTEXITCODE
Get-Content tool\pruebas.txt -Tail 15
if ($codigo -ne 0) { Write-Host 'Fallaron pruebas: el detalle está en tool\pruebas.txt' -ForegroundColor Red; exit 1 }
cmd /c "flutter build apk --release > tool\compilacion.txt 2>&1"
$codigo = $LASTEXITCODE
Get-Content tool\compilacion.txt -Tail 15
if ($codigo -ne 0) { Write-Host 'Falló la compilación: el detalle está en tool\compilacion.txt' -ForegroundColor Red; exit 1 }
$ErrorActionPreference = 'Stop'

Paso 8 'Listo'
$version = (Select-String -Path pubspec.yaml -Pattern '^version:\s*(.+)$').Matches[0].Groups[1].Value.Trim()
$destino = Join-Path ([Environment]::GetFolderPath('Desktop')) "VidrioPresupuestos-$version.apk"
Copy-Item 'build\app\outputs\flutter-apk\app-release.apk' $destino -Force
Write-Host "APK firmado: $destino" -ForegroundColor Green
Write-Host 'Súbelo en AppGallery Connect > tu app > Información de la versión > Paquete de software.'

Paso 9 'Huella SHA-256 (para Firebase App Check)'
$props = Get-Content 'android\key.properties' | ConvertFrom-StringData
$huella = keytool -list -v -keystore $props.storeFile -alias $props.keyAlias -storepass $props.storePassword |
  Select-String 'SHA256:' | Select-Object -First 1
Write-Host "HUELLA $huella"

Paso 10 'Sitio web (aviso de privacidad y portal)'
if ($hayFirebase) {
  firebase deploy --only hosting,firestore --project vidrio-presupuestos-hdgs
  if ($LASTEXITCODE -ne 0) { Write-Host 'No se pudo publicar. Corre: firebase login' -ForegroundColor Yellow }
} else {
  Write-Host 'Sin Firebase CLI: el sitio se publica después (npm install -g firebase-tools).' -ForegroundColor Yellow
}
Write-Host "`nTERMINADO" -ForegroundColor Green
