import 'package:flutter_test/flutter_test.dart';
import 'package:vidrio_presupuestos/features/presupuestos/domain/presupuesto.dart';

void main() {
  test('pendientes y enviadas se corrigen regresando a borrador', () {
    expect(EstadoPresupuesto.enviado.puedeCambiarA(EstadoPresupuesto.borrador), isTrue);
    expect(EstadoPresupuesto.pendiente.puedeCambiarA(EstadoPresupuesto.borrador), isTrue);
    expect(EstadoPresupuesto.aceptado.puedeCambiarA(EstadoPresupuesto.borrador), isFalse);
    expect(
      [
        for (final e in EstadoPresupuesto.values)
          if (e.editable) e,
      ],
      [EstadoPresupuesto.borrador, EstadoPresupuesto.pendiente, EstadoPresupuesto.enviado],
    );
  });

  test('copyWith cambia medidas y piezas sin perder lo demás', () {
    const e = ElementoPresupuesto(
      id: 'a',
      nombre: 'Ventana',
      altoCm: 57,
      anchoCm: 92,
      cantidad: 1,
      precioM2Centavos: 100000,
      pulirCantos: true,
    );
    final c = e.copyWith(anchoCm: 100, cantidad: 2);
    expect([c.anchoCm, c.altoCm, c.cantidad, c.pulirCantos, c.nombre], [100, 57, 2, true, 'Ventana']);
  });
}
