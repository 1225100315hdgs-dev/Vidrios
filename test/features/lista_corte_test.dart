import 'package:flutter_test/flutter_test.dart';
import 'package:vidrio_presupuestos/core/calculos/calculadora_presupuesto.dart';
import 'package:vidrio_presupuestos/features/presupuestos/domain/lista_corte.dart';
import 'package:vidrio_presupuestos/features/presupuestos/domain/presupuesto.dart';

void main() {
  ElementoPresupuesto pieza(String nombre, String vidrio, double ancho, double alto,
          int cantidad, {bool pulir = false}) =>
      ElementoPresupuesto(
        id: nombre,
        nombre: nombre,
        materialNombre: vidrio,
        altoCm: alto,
        anchoCm: ancho,
        cantidad: cantidad,
        precioM2Centavos: 60000,
        pulirCantos: pulir,
      );

  test('agrupa por vidrio, ancho × alto, sin precios', () {
    final p = Presupuesto(
      id: 'p1',
      folio: 'VP-2026-0007',
      fecha: DateTime(2026, 12, 14),
      estado: EstadoPresupuesto.aceptado,
      cliente: const {'id': 'c1', 'nombre': 'Ana', 'telefono': '4181234567'},
      negocio: const {},
      tipoTrabajo: TipoTrabajo.ventanas,
      elementos: [
        pieza('Cocina', 'Claro', 92, 57, 2),
        pieza('Baño', 'Esmerilado', 60, 40, 1, pulir: true),
        pieza('Sala', 'Claro', 120, 100, 1),
      ],
      parametros: const ParametrosCalculo(),
      creadoPor: 'u1',
      actualizadoEn: DateTime(2026, 12, 14),
    );
    final t = ListaCorte.texto(p);
    expect(t, contains('LISTA DE CORTE · VP-2026-0007'));
    expect(t, contains('CLARO'));
    expect(t, contains('• 2 × 92.0 × 57.0  Cocina'));
    expect(t, contains('• 1 × 60.0 × 40.0  Baño (pulir cantos)'));
    // Claro: 2 × 0.5244 + 1.2 = 2.2488 m² → 2.25 m² en 3 piezas
    expect(t, contains('Subtotal: 3 pza · 2.25 m²'));
    expect(t, contains('Total: 4 pieza(s)'));
    expect(t, isNot(contains(r'$')));
  });
}
