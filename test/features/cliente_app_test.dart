import 'package:flutter_test/flutter_test.dart';
import 'package:vidrio_presupuestos/core/calculos/calculadora_presupuesto.dart';
import 'package:vidrio_presupuestos/core/sesion/sesion.dart';
import 'package:vidrio_presupuestos/features/cliente_app/data/cliente_app_repositorio.dart';
import 'package:vidrio_presupuestos/features/cobros/domain/cobro.dart';
import 'package:vidrio_presupuestos/features/configuracion/domain/configuracion_negocio.dart';
import 'package:vidrio_presupuestos/features/pagos/domain/pago.dart';
import 'package:vidrio_presupuestos/features/presupuestos/domain/presupuesto.dart';
import 'package:vidrio_presupuestos/features/usuarios/domain/usuario.dart';

void main() {
  final hoy = DateTime(2026, 12, 15, 10);

  Presupuesto p(String id, EstadoPresupuesto estado, DateTime fecha) => Presupuesto(
        id: id,
        folio: 'VP-$id',
        fecha: fecha,
        estado: estado,
        cliente: const {'id': 'c1', 'nombre': 'Rosa', 'telefono': '4181234567'},
        negocio: const {},
        tipoTrabajo: TipoTrabajo.ventanas,
        elementos: const [],
        parametros: const ParametrosCalculo(),
        creadoPor: 'u1',
        actualizadoEn: fecha,
      );

  group('App del cliente', () {
    test('oculta borradores y pone primero lo que espera respuesta', () {
      final lista = ClienteAppRepositorio.ordenarParaCliente([
        p('viejo', EstadoPresupuesto.aceptado, DateTime(2026, 12, 14)),
        p('borr', EstadoPresupuesto.borrador, DateTime(2026, 12, 15)),
        p('resp', EstadoPresupuesto.enviado, DateTime(2026, 12, 10)),
        p('nuevo', EstadoPresupuesto.rechazado, DateTime(2026, 12, 15)),
      ], hoy);
      expect([for (final x in lista) x.id], ['resp', 'nuevo', 'viejo']);
    });

    test('una cotización vencida ya no espera respuesta', () {
      final vieja = p('v', EstadoPresupuesto.enviado, DateTime(2026, 10, 1));
      expect(ClienteAppRepositorio.esperaRespuesta(vieja, hoy), isFalse);
      final pendiente = p('n', EstadoPresupuesto.pendiente, DateTime(2026, 12, 14));
      expect(ClienteAppRepositorio.esperaRespuesta(pendiente, hoy), isTrue);
    });

    test('trabajos = cotizaciones aprobadas', () {
      final lista = [
        p('a', EstadoPresupuesto.aceptado, hoy),
        p('b', EstadoPresupuesto.enviado, hoy),
      ];
      expect([for (final x in ClienteAppRepositorio.trabajos(lista)) x.id], ['a']);
    });
  });

  group('Invitación de cliente', () {
    test('guarda y lee la ficha del cliente', () {
      final inv = Invitacion.desdeMapa('ABC234', {
        'negocioId': 'n1',
        'negocioNombre': 'Vidrios Cristal',
        'rol': 'cliente',
        'clienteId': 'c1',
        'clienteNombre': 'Rosa',
        'vence': hoy,
        'usado': false,
      });
      expect(inv.rol, Rol.cliente);
      expect(inv.clienteId, 'c1');
      expect(inv.clienteNombre, 'Rosa');
    });

    test('un usuario con rol desconocido queda con los menores permisos', () {
      final u = UsuarioNegocio.desdeMapa('u9', {'nombre': 'X', 'rol': 'empleado', 'activo': true});
      expect(u.rol, Rol.cliente);
    });
  });

  group('Catálogo del cliente', () {
    test('precio público = precio + cargo + IVA, a pesos completos', () {
      expect(ClienteAppRepositorio.precioPublico(60000, const ConfiguracionNegocio()), 69600);
      expect(
          ClienteAppRepositorio.precioPublico(
              10050, const ConfiguracionNegocio(aplicaIva: false, margenPct: 10)),
          11100);
    });
  });

  group('Pagos', () {
    test('opciones: anticipo y total (sin repetir si el anticipo es el 100 %)', () {
      const d = DatosCobro(porcentajeAnticipo: 50);
      expect(AvisoPago.opcionesMonto(450000, d.anticipoCentavos(450000)), [225000, 450000]);
      const todo = DatosCobro(porcentajeAnticipo: 100);
      expect(AvisoPago.opcionesMonto(450000, todo.anticipoCentavos(450000)), [450000]);
    });

    test('lo que resta y si ya está pagado', () {
      final a = AvisoPago.desdeMapa('p1', {
        'clienteId': 'c1',
        'folio': 'VP-1',
        'montoCentavos': 225000,
        'totalCentavos': 450000,
        'metodo': 'transferencia',
        'entrega': 'recoger',
        'estado': 'confirmado',
      });
      expect(a.restaCentavos, 225000);
      expect(a.pagadoCompleto, isFalse);
      expect(a.entrega.etapaFinal, 'Listo para recoger');
      expect(MetodoPago.desde('liga'), MetodoPago.liga);
    });
  });
}
