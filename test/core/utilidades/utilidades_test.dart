import 'package:flutter_test/flutter_test.dart';
import 'package:vidrio_presupuestos/core/utilidades/dinero.dart';
import 'package:vidrio_presupuestos/core/utilidades/importe_letra.dart';
import 'package:vidrio_presupuestos/core/utilidades/validadores.dart';
import 'package:vidrio_presupuestos/features/configuracion/domain/configuracion_negocio.dart';
import 'package:vidrio_presupuestos/features/usuarios/domain/usuario.dart';

void main() {
  group('Dinero', () {
    test('redondeo medio hacia arriba', () {
      expect(Dinero.redondear(19972.5), 19973);
      expect(Dinero.redondear(19972.4999999999), 19973);
      expect(Dinero.redondear(10.4), 10);
    });
    test('lee importes escritos por el usuario', () {
      expect(Dinero.desdeTexto('1,250.50'), 125050);
      expect(Dinero.desdeTexto(r'$300'), 30000);
      expect(Dinero.desdeTexto('12.345'), isNull);
      expect(Dinero.desdeTexto('abc'), isNull);
    });
  });

  group('Importe con letra', () {
    test('ejemplos', () {
      expect(ImporteLetra.desdeCentavos(144803),
          'MIL CUATROCIENTOS CUARENTA Y OCHO PESOS 03/100 M.N.');
      expect(ImporteLetra.numeroALetras(21), 'VEINTIÚN');
      expect(ImporteLetra.numeroALetras(100), 'CIEN');
      expect(ImporteLetra.desdeCentavos(100), 'UN PESO 00/100 M.N.');
    });
  });

  group('Validadores', () {
    test('contraseña: 8 caracteres con letras y números', () {
      expect(Validadores.contrasena('abc12345'), isNull);
      expect(Validadores.contrasena('abcdefgh'), isNotNull);
      expect(Validadores.contrasena('a1'), isNotNull);
    });
    test('teléfono de 10 dígitos', () {
      expect(Validadores.telefono('418 123 4567'), isNull);
      expect(Validadores.telefono('12345'), isNotNull);
    });
    test('medida contra el máximo', () {
      expect(Validadores.medida('120', campo: 'El alto', maximoCm: 400), isNull);
      expect(Validadores.medida('0', campo: 'El alto', maximoCm: 400), isNotNull);
      expect(Validadores.medida('401', campo: 'El alto', maximoCm: 400), isNotNull);
      // Un decimal (milímetros) sí; dos decimales no, porque no se puede cortar.
      expect(Validadores.medida('92.5', campo: 'El ancho', maximoCm: 400), isNull);
      expect(Validadores.medida('92,5', campo: 'El ancho', maximoCm: 400), isNull);
      expect(Validadores.medida('92.55', campo: 'El ancho', maximoCm: 400), contains('un decimal'));
      // Siempre con decimales al mostrar: medidas con 1 y m² con 2.
      expect(Numero.medida(74), '74.0');
      expect(Numero.medida(1250.5), '1,250.5');
      expect(Numero.area(1.2), '1.20 m²');
      expect(Numero.area(2.2488), '2.25 m²');
    });
    test('búsqueda sin acentos', () {
      expect(Validadores.normalizar(' José Núñez '), 'jose nunez');
    });
  });

  test('formato de folio', () {
    expect(ConfiguracionNegocio.formatoFolio('VP', 2026, 1), 'VP-2026-0001');
    expect(ConfiguracionNegocio.formatoFolio('VP', 2026, 12345), 'VP-2026-12345');
  });

  test('códigos de invitación sin letras confusas', () {
    for (var i = 0; i < 50; i++) {
      final c = Invitacion.generarCodigo();
      expect(c.length, 8);
      expect(Invitacion.formatoValido(c), isTrue);
      expect(c.contains(RegExp('[01IOL]')), isFalse);
    }
    expect(Invitacion.formatoValido(' ab-cd2k '), isTrue); // se normaliza
    expect(Invitacion.formatoValido('ABCD0K'), isFalse); // el 0 no se usa
    expect(Invitacion.formatoValido('ABC'), isFalse);
    // Los códigos de 6 que ya se repartieron siguen sirviendo.
    expect(Invitacion.formatoValido('ABCD2K'), isTrue);
    expect(Invitacion.formatoValido('abcd-2kmn'), isTrue);
    expect(Invitacion.formatoValido('ABCD2KM'), isFalse); // 7 no
  });
}
