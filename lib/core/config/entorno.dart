/// Valores que se fijan al compilar con --dart-define.
class Entorno {
  Entorno._();

  /// `--dart-define=USE_EMULATOR=true` conecta la app al Firebase Emulator
  /// Suite (Auth 9099, Firestore 8080) en lugar del proyecto real.
  static const bool usarEmulador = bool.fromEnvironment('USE_EMULATOR');

  /// Host del emulador. En el emulador de Android, la computadora es 10.0.2.2;
  /// en un teléfono físico usa la IP local de tu computadora:
  /// `--dart-define=EMULATOR_HOST=192.168.1.50`.
  static const String hostEmulador =
      String.fromEnvironment('EMULATOR_HOST', defaultValue: '');

  /// Token de depuración de App Check para pruebas con `flutter run`
  /// (`--dart-define=APPCHECK_DEBUG_TOKEN=...`). Debe estar registrado en
  /// Firebase › App Check › Apps › Administrar tokens de depuración.
  /// Vacío: el SDK genera uno y lo imprime en la consola.
  static const String tokenDepuracionAppCheck =
      String.fromEnvironment('APPCHECK_DEBUG_TOKEN', defaultValue: '');

  /// Duración mínima del Splash para que no parpadee en equipos rápidos.
  static const Duration duracionMinimaSplash = Duration(milliseconds: 1200);
}
