import 'dart:async' show TimeoutException;

import 'package:firebase_auth/firebase_auth.dart';

/// Error con un mensaje listo para mostrar al usuario.
class Fallo implements Exception {
  const Fallo(this.mensaje);
  final String mensaje;

  @override
  String toString() => mensaje;

  /// Convierte cualquier error en un mensaje claro en español.
  static String mensajeDe(Object error) {
    if (error is Fallo) return error.mensaje;
    if (error is FirebaseAuthException) {
      // Firebase manda "unknown"/"internal-error" cuando falta configurar algo
      // en la consola (p. ej. CONFIGURATION_NOT_FOUND): se muestra el detalle.
      if (error.code == 'unknown' || error.code == 'internal-error') {
        final m = error.message ?? '';
        if (m.contains('CONFIGURATION_NOT_FOUND')) {
          return 'Falta activar Authentication en la consola de Firebase '
              '(Authentication > Comenzar > Correo/contraseña).';
        }
        return 'No se pudo completar la operación (${error.code}). $m'.trim();
      }
      return mensajeAuth(error.code);
    }
    if (error is FirebaseException) return mensajeFirestore(error.code);
    if (error is TimeoutException) return mensajeFirestore('deadline-exceeded');
    return 'Ocurrió un error inesperado. Inténtalo de nuevo.';
  }

  static String mensajeAuth(String codigo) => switch (codigo) {
    'invalid-email' => 'El correo electrónico no es válido.',
    'user-disabled' => 'Esta cuenta está deshabilitada.',
    'user-not-found' => 'No existe una cuenta con ese correo.',
    'wrong-password' => 'La contraseña es incorrecta.',
    'invalid-credential' || 'INVALID_LOGIN_CREDENTIALS' => 'Correo o contraseña incorrectos.',
    'too-many-requests' => 'Demasiados intentos. Espera unos minutos e inténtalo de nuevo.',
    'network-request-failed' => 'Sin conexión a internet. Revisa tu red.',
    'email-already-in-use' => 'Ya existe una cuenta con ese correo.',
    'weak-password' => 'La contraseña es muy débil.',
    'requires-recent-login' => 'Por seguridad, vuelve a escribir tu contraseña.',
    'operation-not-allowed' => 'El acceso con correo y contraseña no está habilitado en Firebase.',
    _ => 'No se pudo completar la operación ($codigo).',
  };

  static String mensajeFirestore(String codigo) => switch (codigo) {
    'permission-denied' => 'No tienes permiso para hacer esto.',
    // Lo que sí queda en espera sin internet no llega aquí (ver
    // `sinEsperarServidor`): esto no se guardó.
    'unavailable' => 'Sin conexión con el servidor. Revisa tu internet e inténtalo de nuevo.',
    'resource-exhausted' => 'Se llegó al límite gratis de hoy en Firebase. Mañana vuelve a funcionar.',
    'unauthenticated' => 'Tu sesión terminó. Vuelve a entrar.',
    'not-found' => 'El registro ya no existe.',
    'already-exists' => 'El registro ya existe.',
    'deadline-exceeded' => 'El servidor tardó demasiado. Revisa tu internet e inténtalo de nuevo.',
    'aborted' => 'Otra persona modificó el registro. Inténtalo de nuevo.',
    _ => 'No se pudo completar la operación ($codigo).',
  };
}
