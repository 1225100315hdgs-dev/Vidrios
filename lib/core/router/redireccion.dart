import '../sesion/sesion.dart';
import 'rutas.dart';

/// Decide a dónde mandar al usuario según su sesión y la ruta pedida.
/// Devuelve null si puede quedarse donde está. Función pura, probada en
/// test/core/redireccion_test.dart.
String? calcularRedireccion({required Sesion sesion, required String ubicacion}) {
  // Los documentos legales siempre se pueden leer (se enlazan en el registro).
  if (Rutas.esLegal(ubicacion) && sesion.estado != EstadoSesion.cargando) {
    return null;
  }

  switch (sesion.estado) {
    case EstadoSesion.cargando:
      return ubicacion == Rutas.splash ? null : Rutas.splash;

    case EstadoSesion.sinSesion:
      return Rutas.esPublica(ubicacion) ? null : Rutas.login;

    case EstadoSesion.correoNoVerificado:
    case EstadoSesion.sinNegocio:
    case EstadoSesion.inactivo:
      return ubicacion == Rutas.estadoCuenta ? null : Rutas.estadoCuenta;

    case EstadoSesion.activa:
      // El cliente vive en su propia app: no entra a nada de la vidriería.
      if (sesion.rol == Rol.cliente) {
        return Rutas.esDeCliente(ubicacion) ? null : Rutas.clienteInicio;
      }
      final enAcceso =
          ubicacion == Rutas.splash ||
          ubicacion == Rutas.estadoCuenta ||
          Rutas.esPublica(ubicacion) ||
          Rutas.esDeCliente(ubicacion);
      if (enAcceso) return Rutas.inicio;
      if (Rutas.esSoloAdmin(ubicacion) && !sesion.esAdmin) return Rutas.inicio;
      return null;
  }
}
