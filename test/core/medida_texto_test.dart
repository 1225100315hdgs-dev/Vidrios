import 'package:flutter_test/flutter_test.dart';
import 'package:vidrio_presupuestos/core/utilidades/medida_texto.dart';

void main() {
  test('centímetros sin unidad o con cm', () {
    expect(MedidaTexto.aCm('120'), 120);
    expect(MedidaTexto.aCm('92.5'), 92.5);
    expect(MedidaTexto.aCm('92,5 cm'), 92.5);
  });

  test('metros y milímetros', () {
    expect(MedidaTexto.aCm('1.20m'), 120);
    expect(MedidaTexto.aCm('1,2 m'), 120);
    expect(MedidaTexto.aCm('1205mm'), 120.5);
  });

  test('pulgadas, también con fracción', () {
    expect(MedidaTexto.aCm('48in'), 121.9);
    expect(MedidaTexto.aCm('48"'), 121.9);
    expect(MedidaTexto.aCm('47 1/2"'), 120.7);
    expect(MedidaTexto.aCm('3/4 pulg'), 1.9);
  });

  test('textos que no son medida', () {
    expect(MedidaTexto.aCm(''), isNull);
    expect(MedidaTexto.aCm('abc'), isNull);
    expect(MedidaTexto.aCm('1/2 cm'), isNull); // fracción solo en pulgadas
    expect(MedidaTexto.aCm('3/0"'), isNull);
  });

  test('detecta si el texto trae unidad', () {
    expect(MedidaTexto.tieneUnidad('120'), isFalse);
    expect(MedidaTexto.tieneUnidad('120cm'), isFalse);
    expect(MedidaTexto.tieneUnidad('1.2m'), isTrue);
    expect(MedidaTexto.tieneUnidad('48"'), isTrue);
  });
}
