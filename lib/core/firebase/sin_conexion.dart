import 'dart:async';

/// Escrituras que funcionan sin internet.
///
/// Firestore guarda cada cambio en el teléfono al instante (caché local) y lo
/// sube solo al volver la conexión. Pero el Future de `set`, `update` o
/// `commit` termina hasta que el servidor confirma, así que sin internet la
/// pantalla se quedaría "guardando…" para siempre.
///
/// Con [sinEsperarServidor] se espera un momento a la confirmación; si no
/// llega, se sigue: el cambio ya está guardado en el teléfono y queda
/// pendiente de subir. Un error inmediato (p. ej. sin permiso) sí se lanza.
extension EscrituraSinConexion on Future<void> {
  Future<void> sinEsperarServidor(
      [Duration espera = const Duration(seconds: 4)]) async {
    try {
      await timeout(espera);
    } on TimeoutException {
      // Pendiente de subir: Firestore lo sincroniza solo al reconectar.
    }
  }
}
