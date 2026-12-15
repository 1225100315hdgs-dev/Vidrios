import 'package:flutter_test/flutter_test.dart';
import 'package:vidrio_presupuestos/core/router/redireccion.dart';
import 'package:vidrio_presupuestos/core/router/rutas.dart';
import 'package:vidrio_presupuestos/core/sesion/sesion.dart';

void main() {
  const admin = Sesion(
      estado: EstadoSesion.activa,
      uid: 'a',
      negocioId: 'n1',
      rol: Rol.administrador);
  const empleado = Sesion(
      estado: EstadoSesion.activa, uid: 'e', negocioId: 'n1', rol: Rol.empleado);

  String? ir(Sesion s, String ruta) =>
      calcularRedireccion(sesion: s, ubicacion: ruta);

  group('Mientras carga', () {
    test('todo se queda en el Splash', () {
      expect(ir(Sesion.cargando, Rutas.splash), isNull);
      expect(ir(Sesion.cargando, Rutas.inicio), Rutas.splash);
      expect(ir(Sesion.cargando, Rutas.login), Rutas.splash);
    });
  });

  group('Sin sesión', () {
    test('va al login y puede usar las rutas públicas', () {
      expect(ir(Sesion.sinSesion, Rutas.splash), Rutas.login);
      expect(ir(Sesion.sinSesion, Rutas.inicio), Rutas.login);
      expect(ir(Sesion.sinSesion, Rutas.configuracion), Rutas.login);
      expect(ir(Sesion.sinSesion, Rutas.login), isNull);
      expect(ir(Sesion.sinSesion, Rutas.registro), isNull);
      expect(ir(Sesion.sinSesion, Rutas.invitacion), isNull);
      expect(ir(Sesion.sinSesion, Rutas.recuperar), isNull);
    });
  });

  group('Cuenta que aún no puede entrar', () {
    for (final estado in [
      EstadoSesion.correoNoVerificado,
      EstadoSesion.sinNegocio,
      EstadoSesion.inactivo,
    ]) {
      test('$estado siempre va a estado de cuenta', () {
        final s = Sesion(estado: estado, uid: 'x');
        expect(ir(s, Rutas.inicio), Rutas.estadoCuenta);
        expect(ir(s, Rutas.login), Rutas.estadoCuenta);
        expect(ir(s, Rutas.estadoCuenta), isNull);
      });
    }
  });

  group('Sesión activa', () {
    test('sale del Splash, del login y de estado de cuenta hacia Inicio', () {
      expect(ir(empleado, Rutas.splash), Rutas.inicio);
      expect(ir(empleado, Rutas.login), Rutas.inicio);
      expect(ir(empleado, Rutas.estadoCuenta), Rutas.inicio);
    });

    test('las pestañas están permitidas para todos', () {
      for (final r in [Rutas.inicio, Rutas.catalogo, Rutas.presupuestos, Rutas.mas]) {
        expect(ir(empleado, r), isNull);
        expect(ir(admin, r), isNull);
      }
    });

    test('el empleado no entra a rutas de administrador', () {
      for (final r in Rutas.soloAdmin) {
        expect(ir(empleado, r), Rutas.inicio, reason: r);
      }
      expect(ir(empleado, '${Rutas.usuarios}/abc'), Rutas.inicio);
    });

    test('el administrador sí entra', () {
      for (final r in Rutas.soloAdmin) {
        expect(ir(admin, r), isNull, reason: r);
      }
      expect(ir(admin, '${Rutas.usuarios}/abc'), isNull);
    });

    test('el catálogo se consulta, pero solo el admin lo edita', () {
      expect(ir(empleado, Rutas.producto('m1')), isNull);
      expect(ir(empleado, Rutas.materialEditar('m1')), Rutas.inicio);
      expect(ir(admin, Rutas.materialEditar('m1')), isNull);
      expect(ir(empleado, Rutas.galeria), isNull);
    });

    test('una ruta que solo comparte prefijo no se confunde', () {
      // "/mas/usuariosx" no es "/mas/usuarios"
      expect(Rutas.esSoloAdmin('${Rutas.usuarios}x'), isFalse);
    });
  });

  group('Rol', () {
    test('lee los valores guardados en Firestore', () {
      expect(Rol.desde('admin'), Rol.administrador);
      expect(Rol.desde('empleado'), Rol.empleado);
      expect(Rol.desde('otro'), isNull);
      expect(Rol.desde(null), isNull);
    });
  });
}
