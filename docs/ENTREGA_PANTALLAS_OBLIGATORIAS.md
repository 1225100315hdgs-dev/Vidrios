# Entrega — Pantallas obligatorias (v2.0)

Se implementaron las 20 pantallas obligatorias. La autoevaluación con espacio
para capturas está en el documento "Pantallas obligatorias — Vidrio Presupuestos".

## Preparar
1. `flutter pub get`
2. `flutterfire configure` (reemplaza lib/firebase_options.dart de ejemplo)
3. `firebase deploy --only firestore:rules,firestore:indexes`
   o bien `firebase emulators:start` y ejecutar con
   `flutter run --dart-define=USE_EMULATOR=true`

## Verificar
- `flutter analyze` y `flutter test` (no se ejecutaron al generar el código).
- Crear la vidriería (administrador), invitar a un empleado desde Más > Usuarios
  y entrar con el código: el empleado no ve Usuarios ni Configuración, ni el
  costo de compra en el catálogo.
- Crear un presupuesto, ver el PDF y enviarlo por WhatsApp.

## Pendiente
Ver la sección "Observaciones del esquema" del documento.
