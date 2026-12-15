import 'package:flutter_test/flutter_test.dart';
import 'package:vidrio_presupuestos/core/calculos/calculadora_presupuesto.dart';
import 'package:vidrio_presupuestos/features/agenda/domain/visita.dart';
import 'package:vidrio_presupuestos/features/presupuestos/domain/presupuesto.dart';
import 'package:vidrio_presupuestos/features/puntos/domain/puntos.dart';
import 'package:vidrio_presupuestos/features/trabajo/domain/seguimiento.dart';

void main() {
  const pieza = ElementoPresupuesto(
    id: 'e1',
    nombre: 'Ventana',
    materialNombre: 'Claro',
    altoCm: 100,
    anchoCm: 120,
    cantidad: 1,
    precioM2Centavos: 60000,
  );

  Presupuesto p(String id, EstadoPresupuesto estado,
          {String clienteId = 'c1', List<CambioEstado> historial = const []}) =>
      Presupuesto(
        id: id,
        folio: 'VP-$id',
        fecha: DateTime(2026, 12, 1, 9),
        estado: estado,
        cliente: {'id': clienteId, 'nombre': 'Ana López', 'telefono': '4181234567'},
        negocio: const {},
        tipoTrabajo: TipoTrabajo.ventanas,
        elementos: const [pieza],
        parametros: const ParametrosCalculo(),
        historial: historial,
        creadoPor: 'u1',
        actualizadoEn: DateTime(2026, 12, 1),
      );

  group('Seguimiento del trabajo', () {
    test('etapa según el estado de la cotización y el seguimiento', () {
      expect(LineaTrabajo.etapaDe(p('a', EstadoPresupuesto.enviado), null), EtapaTrabajo.cotizado);
      expect(LineaTrabajo.etapaDe(p('a', EstadoPresupuesto.aceptado), null), EtapaTrabajo.aprobado);
      const s = Seguimiento(presupuestoId: 'a', etapa: EtapaTrabajo.corte);
      expect(LineaTrabajo.etapaDe(p('a', EstadoPresupuesto.aceptado), s), EtapaTrabajo.corte);
      // Si después se cancela, la línea regresa a "Cotizado".
      expect(LineaTrabajo.etapaDe(p('a', EstadoPresupuesto.cancelado), s), EtapaTrabajo.cotizado);
    });

    test('orden, siguiente y avance', () {
      expect(EtapaTrabajo.cotizado.siguiente, EtapaTrabajo.aprobado);
      expect(EtapaTrabajo.instalacion.siguiente, EtapaTrabajo.terminado);
      expect(EtapaTrabajo.terminado.siguiente, isNull);
      expect(EtapaTrabajo.cotizado.avance, 0);
      expect(EtapaTrabajo.terminado.avance, 1);
      expect(EtapaTrabajo.guardables, isNot(contains(EtapaTrabajo.cotizado)));
      expect(EtapaTrabajo.desde('instalacion'), EtapaTrabajo.instalacion);
    });

    test('solo avanza una cotización aprobada', () {
      expect(LineaTrabajo.puedeAvanzar(p('a', EstadoPresupuesto.aceptado)), isTrue);
      expect(LineaTrabajo.puedeAvanzar(p('a', EstadoPresupuesto.enviado)), isFalse);
    });

    test('fechas: cotizado = fecha de la cotización; aprobado = historial', () {
      final aprobada = DateTime(2026, 12, 3, 12);
      final cot = p('a', EstadoPresupuesto.aceptado, historial: [
        CambioEstado(
            estado: EstadoPresupuesto.aceptado, fecha: aprobada, usuarioNombre: 'Hugo'),
      ]);
      expect(LineaTrabajo.fechaDe(EtapaTrabajo.cotizado, cot, null), cot.fecha);
      expect(LineaTrabajo.fechaDe(EtapaTrabajo.aprobado, cot, null), aprobada);
      expect(LineaTrabajo.fechaDe(EtapaTrabajo.corte, cot, null), isNull);
    });

    test('el historial agrega el paso y se limita a 50', () {
      final largo = Seguimiento(
        presupuestoId: 'a',
        etapa: EtapaTrabajo.corte,
        historial: [
          for (var i = 0; i < 50; i++)
            PasoSeguimiento(etapa: EtapaTrabajo.corte, fecha: DateTime(2026, 12, 1)),
        ],
      );
      final h = LineaTrabajo.historialCon(largo, EtapaTrabajo.instalacion,
          cuando: DateTime(2026, 12, 5), porNombre: 'Hugo', aFecha: (d) => d);
      expect(h, hasLength(50));
      expect(h.last['etapa'], 'instalacion');
      expect(h.last['porNombre'], 'Hugo');
    });

    test('mensaje al cliente con primer nombre, folio y negocio', () {
      final m = EtapaTrabajo.corte
          .mensajeCliente(cliente: 'Ana López', folio: 'VP-7', negocio: 'Vidriería Cristal');
      expect(m, startsWith('Hola Ana,'));
      expect(m, contains('VP-7'));
      expect(m, endsWith('— Vidriería Cristal'));
      for (final e in EtapaTrabajo.values) {
        expect(e.mensajeCliente(cliente: '', folio: 'X'), startsWith('Hola,'));
      }
    });
  });

  group('Agenda de visitas', () {
    Visita v(String id, DateTime fecha, {EstadoVisita estado = EstadoVisita.programada}) =>
        Visita(id: id, clienteNombre: 'Ana', fecha: fecha, direccion: 'Hidalgo 5', estado: estado);

    final ahora = DateTime(2026, 12, 15, 7);

    test('recordatorio 1 hora antes y a las 8:00 del mismo día', () {
      final r = PlanVisitas.calcular([v('a', DateTime(2026, 12, 15, 12))], ahora);
      expect(r, hasLength(2));
      expect(r[0].cuando, DateTime(2026, 12, 15, 11));
      expect(r[0].titulo, contains('Ana'));
      expect(r[0].cuerpo, contains('12:00'));
      expect(r[1].cuando, DateTime(2026, 12, 15, 8));
      expect(r.every((x) => x.presupuestoId == 'visita:a'), isTrue);
    });

    test('sin aviso de la mañana si la visita es temprano', () {
      final r = PlanVisitas.calcular([v('b', DateTime(2026, 12, 15, 9))], ahora);
      expect(r, hasLength(1));
      expect(r.single.cuando, DateTime(2026, 12, 15, 8));
    });

    test('nada para visitas pasadas, realizadas o canceladas', () {
      final r = PlanVisitas.calcular([
        v('c', DateTime(2026, 12, 14, 12)),
        v('d', DateTime(2026, 12, 16, 12), estado: EstadoVisita.realizada),
        v('e', DateTime(2026, 12, 16, 12), estado: EstadoVisita.cancelada),
      ], ahora);
      expect(r, isEmpty);
    });

    test('ids en su propio rango, distintos de las cotizaciones', () {
      final id = PlanVisitas.idBase('visita1');
      expect(id, greaterThanOrEqualTo(1 << 30));
      expect(id, lessThan(1 << 31));
      expect(PlanVisitas.idBase('visita1'), id);
      expect(PlanVisitas.idBase('visita2'), isNot(id));
    });

    test('calendario: diciembre 2026 empieza en martes', () {
      final dias = Calendario.diasDelMes(2026, 12);
      expect(dias.length % 7, 0);
      expect(dias.first, isNull); // lunes 30 de noviembre: hueco
      expect(dias[1], DateTime(2026, 12, 1));
      expect(dias.whereType<DateTime>().length, 31);
      expect(Calendario.diasDelMes(2027, 2).whereType<DateTime>().length, 28);
    });

    test('fin y día de la visita', () {
      final x = v('f', DateTime(2026, 12, 15, 10, 30));
      expect(x.fin, DateTime(2026, 12, 15, 11, 30));
      expect(x.esDelDia(DateTime(2026, 12, 15, 23)), isTrue);
      expect(x.esDelDia(DateTime(2026, 12, 16)), isFalse);
      expect(x.aMapa('F')['telefono'], '');
    });
  });

  group('Programa de puntos', () {
    MovimientoPuntos m(String cliente, int puntos,
            {TipoMovimiento tipo = TipoMovimiento.ajuste, String presupuestoId = '', String nombre = ''}) =>
        MovimientoPuntos(
          id: '$cliente$puntos$presupuestoId',
          clienteId: cliente,
          clienteNombre: nombre,
          tipo: tipo,
          puntos: puntos,
          presupuestoId: presupuestoId,
          fecha: DateTime(2026, 12, 1),
        );

    test('1 punto por cada \$20 y 1 punto = \$1', () {
      expect(ProgramaPuntos.puntosPorCompra(100000), 50); // $1,000
      expect(ProgramaPuntos.puntosPorCompra(1999), 0);
      expect(ProgramaPuntos.puntosPorCompra(0), 0);
      expect(ProgramaPuntos.valorCentavos(150), 15000);
      expect(ProgramaPuntos.idCompra('abc'), 'compra_abc');
    });

    test('saldo con canjes negativos', () {
      expect(ProgramaPuntos.saldo([m('c1', 120), m('c1', 100), m('c1', -150)]), 70);
    });

    test('compras pendientes: aprobadas del cliente sin acreditar', () {
      final cotizaciones = [
        p('a', EstadoPresupuesto.aceptado),
        p('b', EstadoPresupuesto.aceptado),
        p('c', EstadoPresupuesto.enviado),
        p('d', EstadoPresupuesto.aceptado, clienteId: 'otro'),
      ];
      final movs = [m('c1', 30, tipo: TipoMovimiento.compra, presupuestoId: 'a')];
      final pendientes = ProgramaPuntos.comprasPendientes('c1', cotizaciones, movs);
      expect(pendientes.map((x) => x.id), ['b']);
      expect(ProgramaPuntos.puntosPorCompra(pendientes.single.totalCentavos), greaterThan(0));
    });

    test('ranking de mayor a menor, sin saldos en cero', () {
      final r = ProgramaPuntos.ranking([
        m('a', 50, nombre: 'Ana'),
        m('b', 200, nombre: 'Beto'),
        m('c', 100, nombre: 'Caro'),
        m('c', -100),
      ]);
      expect(r.map((x) => x.$2), ['Beto', 'Ana']);
      expect(r.first.$3, 200);
    });

    test('validación del canje', () {
      expect(ProgramaPuntos.validarCanje(50, 500), isNotNull); // menos del mínimo
      expect(ProgramaPuntos.validarCanje(600, 500), isNotNull); // más que el saldo
      expect(ProgramaPuntos.validarCanje(100, 500), isNull);
    });
  });
}
