import 'package:flutter_test/flutter_test.dart';
import 'package:vidrio_presupuestos/core/calculos/calculadora_presupuesto.dart';
import 'package:vidrio_presupuestos/core/notificaciones/recordatorios.dart';
import 'package:vidrio_presupuestos/features/presupuestos/domain/presupuesto.dart';

void main() {
  Presupuesto p(String id, DateTime fecha, EstadoPresupuesto estado) => Presupuesto(
        id: id,
        folio: 'VP-$id',
        fecha: fecha,
        estado: estado,
        cliente: const {'id': 'c1', 'nombre': 'Ana', 'telefono': '4181234567'},
        negocio: const {},
        tipoTrabajo: TipoTrabajo.ventanas,
        elementos: const [],
        parametros: const ParametrosCalculo(),
        vigenciaDias: 15,
        creadoPor: 'u1',
        actualizadoEn: fecha,
      );

  final ahora = DateTime(2026, 12, 14, 9);

  test('enviada hoy: seguimiento en 2 días y aviso un día antes de vencer', () {
    final r = PlanRecordatorios.calcular(
        [p('a', DateTime(2026, 12, 14, 8), EstadoPresupuesto.enviado)], ahora);
    expect(r, hasLength(2));
    expect(r[0].cuando, DateTime(2026, 12, 16, 10));
    expect(r[0].titulo, contains('Ana'));
    // Vigencia de 15 días: vence el 29/12, se avisa el 28/12 a las 10:00.
    expect(r[1].cuando, DateTime(2026, 12, 28, 10));
    expect(r[1].titulo, contains('VP-a'));
    expect(r.every((x) => x.presupuestoId == 'a'), isTrue);
  });

  test('sin recordatorios para aceptadas, rechazadas o borradores', () {
    final r = PlanRecordatorios.calcular([
      p('b', DateTime(2026, 12, 14), EstadoPresupuesto.aceptado),
      p('c', DateTime(2026, 12, 14), EstadoPresupuesto.rechazado),
      p('d', DateTime(2026, 12, 14), EstadoPresupuesto.borrador),
    ], ahora);
    expect(r, isEmpty);
  });

  test('no programa horas que ya pasaron', () {
    // Hecha hace 5 días: el seguimiento ya pasó, el de "vence mañana" no.
    final r = PlanRecordatorios.calcular(
        [p('e', DateTime(2026, 12, 9), EstadoPresupuesto.pendiente)], ahora);
    expect(r, hasLength(1));
    expect(r.single.titulo, startsWith('Vence mañana'));
  });

  test('ids estables, pares y distintos por cotización', () {
    final a = PlanRecordatorios.idBase('abc123');
    expect(PlanRecordatorios.idBase('abc123'), a);
    expect(a.isEven, isTrue);
    expect(a, greaterThanOrEqualTo(1000));
    expect(a, lessThan(1 << 30));
    expect(PlanRecordatorios.idBase('abc124'), isNot(a));
  });
}
