import 'package:flutter_test/flutter_test.dart';
import 'package:vidrio_presupuestos/core/calculos/calculadora_presupuesto.dart';
import 'package:vidrio_presupuestos/features/agenda/domain/visita.dart';
import 'package:vidrio_presupuestos/features/inicio/domain/avisos_vidrin.dart';
import 'package:vidrio_presupuestos/features/inicio/domain/buscador.dart';
import 'package:vidrio_presupuestos/features/presupuestos/domain/presupuesto.dart';
import 'package:vidrio_presupuestos/features/presupuestos/domain/venta.dart';

void main() {
  group('Buscador', () {
    test('ignora acentos, mayúsculas y orden de palabras', () {
      expect(Buscador.coincide(['C-0142', 'Sra. López'], 'lopez'), isTrue);
      expect(Buscador.coincide(['Ventana sala', 'Sra. López'], 'LÓPEZ vent'), isTrue);
      expect(Buscador.coincide(['Ventana sala'], 'espejo'), isFalse);
      expect(Buscador.coincide(['Agenda'], ''), isTrue);
    });

    test('busca teléfonos por dígitos', () {
      expect(Buscador.coincide(['Ana', '418 126 5614'], '1265614'), isTrue);
      expect(Buscador.coincide(['Ana', '418 126 5614'], '999'), isFalse);
    });

    test('reconoce preguntas para Vidrín', () {
      expect(Buscador.parecePregunta('¿qué vidrio va en un cancel?'), isTrue);
      expect(Buscador.parecePregunta('cuánto sale un espejo de 120x90'), isTrue);
      expect(Buscador.parecePregunta('Juan Pérez'), isFalse);
      expect(Buscador.parecePregunta('C-0142'), isFalse);
    });
  });

  group('Vidrín te avisa', () {
    final ahora = DateTime(2026, 12, 15, 10);
    const pieza = ElementoPresupuesto(
      id: 'e1',
      nombre: 'Ventana',
      materialNombre: 'Claro 6 mm',
      altoCm: 100,
      anchoCm: 120,
      cantidad: 2,
      precioM2Centavos: 60000,
    );

    Presupuesto p(String id, EstadoPresupuesto estado, DateTime fecha, {int vigencia = 15, DateTime? actualizado}) =>
        Presupuesto(
          id: id,
          folio: 'VP-$id',
          fecha: fecha,
          estado: estado,
          cliente: const {'id': 'c1', 'nombre': 'Ana López', 'telefono': '4181234567'},
          negocio: const {},
          tipoTrabajo: TipoTrabajo.ventanas,
          elementos: const [pieza],
          parametros: const ParametrosCalculo(),
          vigenciaDias: vigencia,
          creadoPor: 'u1',
          actualizadoEn: actualizado ?? fecha,
        );

    Venta v(int total, DateTime fecha) => Venta(
      id: '$total$fecha',
      folio: 'VP',
      clienteNombre: 'X',
      totalCentavos: total,
      pagadoCentavos: 0,
      estado: EstadoVenta.registrada,
      fecha: fecha,
    );

    List<AvisoVidrin> calcular({
      List<Presupuesto> pres = const [],
      List<Venta> ventas = const [],
      List<Visita> visitas = const [],
      bool admin = true,
    }) => AvisosVidrin.calcular(
      presupuestos: pres,
      ventas: ventas,
      visitas: visitas,
      ahora: ahora,
      rutaPresupuesto: (id) => '/p/$id',
      rutaAgenda: '/agenda',
      rutaPresupuestos: '/p',
      rutaReportes: admin ? '/r' : null,
    );

    test('sin datos: todo en orden', () {
      final a = calcular();
      expect(a.single.tipo, TipoAviso.enOrden);
    });

    test('visitas de hoy primero, con la hora de la próxima', () {
      final a = calcular(
        visitas: [
          Visita(
            id: '1',
            clienteNombre: 'Ana',
            fecha: DateTime(2026, 12, 15, 12, 30),
            direccion: 'Hidalgo 5',
            estado: EstadoVisita.programada,
          ),
          Visita(
            id: '2',
            clienteNombre: 'Juan',
            fecha: DateTime(2026, 12, 15, 9),
            direccion: 'Centro',
            estado: EstadoVisita.programada,
          ),
        ],
      );
      expect(a.first.tipo, TipoAviso.visitas);
      expect(a.first.titulo, 'Hoy tienes una visita'); // la de las 9 ya pasó
      expect(a.first.detalle, contains('12:30'));
    });

    test('por vencer, sin respuesta y sin enviar', () {
      final a = calcular(
        pres: [
          p('1', EstadoPresupuesto.enviado, DateTime(2026, 12, 1), vigencia: 15),
          p('2', EstadoPresupuesto.enviado, DateTime(2026, 12, 10), vigencia: 30),
          p('3', EstadoPresupuesto.borrador, DateTime(2026, 12, 13)),
        ],
      );
      final tipos = a.map((x) => x.tipo).toList();
      expect(tipos.take(3), [TipoAviso.vence, TipoAviso.seguimiento, TipoAviso.sinEnviar]);
      expect(a.first.ruta, '/p/1');
    });

    test('celebra cuando vas arriba del mes pasado', () {
      final a = calcular(
        ventas: [
          v(300000, DateTime(2026, 12, 5)),
          v(100000, DateTime(2026, 11, 8)),
          v(900000, DateTime(2026, 11, 25)), // después del día 15: no cuenta
        ],
      );
      expect(a.first.tipo, TipoAviso.celebracion);
      expect(a.first.titulo, contains('200%'));
      expect(
        calcular(
          ventas: [v(300000, DateTime(2026, 12, 5)), v(100000, DateTime(2026, 11, 8))],
          admin: false,
        ).first.accion,
        isNull,
      );
    });

    test('vidrio estrella con 3 o más piezas en el mes', () {
      final a = calcular(
        pres: [
          p('1', EstadoPresupuesto.aceptado, DateTime(2026, 12, 2)),
          p('2', EstadoPresupuesto.aceptado, DateTime(2026, 12, 3)),
        ],
      );
      expect(a.any((x) => x.tipo == TipoAviso.estrella && x.titulo.contains('Claro 6 mm')), isTrue);
    });
  });
}
