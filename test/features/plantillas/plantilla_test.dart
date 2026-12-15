import 'package:flutter_test/flutter_test.dart';
import 'package:vidrio_presupuestos/features/plantillas/domain/plantilla.dart';

void main() {
  group('Ventana corrediza', () {
    final p = Plantillas.ventanaCorrediza;

    test('2 hojas: cada hoja cubre la mitad más el traslape, menos el marco', () {
      // (150 + 5) / 2 - 4 = 73.5 ; alto 120 - 4 = 116
      final piezas = p.generar(p.valoresIniciales);
      expect(piezas, hasLength(1));
      expect(piezas.first.cantidad, 2);
      expect(piezas.first.anchoCm, 73.5);
      expect(piezas.first.altoCm, 116);
      expect(p.cantidadesAccesorios(p.valoresIniciales),
          {'rodamientos': 4, 'jaladeras': 2});
    });

    test('3 hojas', () {
      final v = {...p.valoresIniciales, 'ancho': 240.0, 'hojas': 3.0};
      // (240 + 5*2) / 3 - 4 = 79.33 -> 79.3
      expect(p.generar(v).first.anchoCm, 79.3);
      expect(p.cantidadesAccesorios(v)['rodamientos'], 6);
    });

    test('rechaza hojas fuera de rango o con decimales', () {
      expect(() => p.generar({...p.valoresIniciales, 'hojas': 5.0}),
          throwsA(isA<ErrorPlantilla>()));
      expect(p.validar({...p.valoresIniciales, 'hojas': 2.5}), isNotEmpty);
    });

    test('rechaza datos faltantes', () {
      expect(p.validar({'ancho': 100}), isNotEmpty);
    });
  });

  test('cancel corredizo: fijo y corrediza iguales, con pulido', () {
    final p = Plantillas.cancelCorredizo;
    final piezas = p.generar(p.valoresIniciales);
    // (120 + 5) / 2 - 3 = 59.5 ; 190 - 3 = 187
    expect(piezas.map((x) => x.nombre), ['Hoja fija', 'Hoja corrediza']);
    expect(piezas.every((x) => x.anchoCm == 59.5 && x.altoCm == 187), isTrue);
    expect(piezas.every((x) => x.pulirCantos), isTrue);
    expect(piezas.last.perforaciones, 2);
  });

  test('puerta abatible: 3 bisagras si pasa de 2 m', () {
    final p = Plantillas.puertaAbatible;
    final piezas = p.generar(p.valoresIniciales);
    expect(piezas.single.anchoCm, 89.4); // 90 - 2 x 0.3
    expect(piezas.single.altoCm, 208.7); // 210 - 1 - 0.3
    expect(p.cantidadesAccesorios(p.valoresIniciales)['bisagras'], 3);
    expect(
        p.cantidadesAccesorios({...p.valoresIniciales, 'alto': 190.0})['bisagras'],
        2);
  });

  test('división de oficina en módulos iguales', () {
    final p = Plantillas.division;
    final pieza = p.generar(p.valoresIniciales).single;
    // (400 - 0.5 x 5) / 4 = 99.375 -> 99.4 ; 240 - 1 = 239
    expect(pieza.cantidad, 4);
    expect(pieza.anchoCm, 99.4);
    expect(pieza.altoCm, 239);
  });

  test('espejo: tornillos por pieza', () {
    final p = Plantillas.espejo;
    final v = {...p.valoresIniciales, 'cantidad': 3.0};
    expect(p.generar(v).single.cantidad, 3);
    expect(p.cantidadesAccesorios(v)['tornillos'], 12);
  });

  test('todas las plantillas generan piezas con sus valores iniciales', () {
    for (final p in Plantillas.todas) {
      final piezas = p.generar(p.valoresIniciales);
      expect(piezas, isNotEmpty, reason: p.nombre);
      expect(piezas.every((x) => x.altoCm > 0 && x.anchoCm > 0), isTrue,
          reason: p.nombre);
    }
    expect(Plantillas.todas.map((p) => p.id).toSet(), hasLength(Plantillas.todas.length));
  });
}
