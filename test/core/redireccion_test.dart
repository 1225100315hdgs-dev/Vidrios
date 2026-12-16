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
  const cliente = Sesion(
      estado: EstadoSesion.activa,
      uid: 'c',
      negocioId: 'n1',
      rol: Rol.cliente,
      clienteId: 'c1');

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

  group('Sesión activa del administrador', () {
    test('sale del Splash, del login y de estado de cuenta hacia Inicio', () {
      expect(ir(admin, Rutas.splash), Rutas.inicio);
      expect(ir(admin, Rutas.login), Rutas.inicio);
      expect(ir(admin, Rutas.estadoCuenta), Rutas.inicio);
    });

    test('entra a las pestañas y a las rutas de administrador', () {
      for (final r in [Rutas.inicio, Rutas.catalogo, Rutas.presupuestos, Rutas.mas]) {
        expect(ir(admin, r), isNull);
      }
      for (final r in Rutas.soloAdmin) {
        expect(ir(admin, r), isNull, reason: r);
      }
      expect(ir(admin, '${Rutas.usuarios}/abc'), isNull);
      expect(ir(admin, Rutas.materialEditar('m1')), isNull);
    });

    test('no se mete a la app del cliente', () {
      expect(ir(admin, Rutas.clienteInicio), Rutas.inicio);
      expect(ir(admin, Rutas.clienteCotizacion('p1')), Rutas.inicio);
    });

    test('una ruta que solo comparte prefijo no se confunde', () {
      // "/mas/usuariosx" no es "/mas/usuarios"
      expect(Rutas.esSoloAdmin('${Rutas.usuarios}x'), isFalse);
      // "/clientes/x" (fichas, del admin) no es la app del cliente.
      expect(Rutas.esDeCliente('/clientes/x'), isFalse);
      expect(Rutas.esDeCliente('${Rutas.clienteInicio}x'), isFalse);
    });
  });

  group('Sesión activa del cliente', () {
    test('siempre termina en su app', () {
      for (final r in [
        Rutas.splash,
        Rutas.login,
        Rutas.estadoCuenta,
        Rutas.inicio,
        Rutas.catalogo,
        Rutas.presupuestos,
        Rutas.mas,
        Rutas.trabajos,
        Rutas.puntos,
        '/clientes/c1',
        '/firma/p1',
        ...Rutas.soloAdmin,
      ]) {
        expect(ir(cliente, r), Rutas.clienteInicio, reason: r);
      }
    });

    test('dentro de su app y en los documentos legales se queda', () {
      expect(ir(cliente, Rutas.clienteInicio), isNull);
      expect(ir(cliente, Rutas.clienteCuenta), isNull);
      expect(ir(cliente, Rutas.clienteCotizacion('p1')), isNull);
      expect(ir(cliente, Rutas.clienteFirma('p1')), isNull);
      expect(ir(cliente, Rutas.privacidad), isNull);
    });

    test('esCliente pide la ficha vinculada', () {
      expect(cliente.esCliente, isTrue);
      expect(cliente.esAdmin, isFalse);
      const sinFicha = Sesion(
          estado: EstadoSesion.activa, uid: 'c', negocioId: 'n1', rol: Rol.cliente);
      expect(sinFicha.esCliente, isFalse);
      expect(admin.esCliente, isFalse);
    });
  });

  group('Rol', () {
    test('lee los valores guardados en Firestore', () {
      expect(Rol.desde('admin'), Rol.administrador);
      expect(Rol.desde('cliente'), Rol.cliente);
      // El rol de empleado ya no existe.
      expect(Rol.desde('empleado'), isNull);
      expect(Rol.desde('otro'), isNull);
      expect(Rol.desde(null), isNull);
    });
  });
}
