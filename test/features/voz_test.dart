import 'package:flutter_test/flutter_test.dart';
import 'package:vidrio_presupuestos/core/router/rutas.dart';
import 'package:vidrio_presupuestos/features/catalogo/domain/catalogo.dart';
import 'package:vidrio_presupuestos/features/ia/domain/voz.dart';

MaterialCatalogo m(String id, String nombre, double grosor, {String tipo = ''}) => MaterialCatalogo(
  id: id,
  nombre: nombre,
  categoria: 'Vidrio',
  tipoVidrio: tipo,
  grosorMm: grosor,
  precioCentavos: 60000,
  activo: true,
  actualizadoEn: DateTime(2026, 12, 1),
);

void main() {
  group('Cotización dictada', () {
    test('lee cliente, teléfono, vidrio, instalación y medidas en metros', () {
      final r = CotizacionVoz.desdeRespuesta('''
{"transcripcion":"Para Laura Méndez tres ventanas de uno veinte por uno cincuenta",
 "cliente":"Laura Méndez","telefono":"418 123 4567","material":"claro de seis",
 "instalacion":true,
 "medidas":[{"ancho":1.2,"alto":1.5,"piezas":3,"unidad":"m"},{"ancho":80,"alto":60,"unidad":"cm","dudosa":true}]}
''');
      expect(r.cliente, 'Laura Méndez');
      expect(r.telefono, '4181234567');
      expect(r.instalacion, isTrue);
      expect(r.medidas.map((x) => x.parametro), ['120x150x3', '80x60x1']);
      expect(r.medidas.last.dudosa, isTrue);
      expect(r.vacia, isFalse);
    });

    test('respuesta rota o vacía no truena', () {
      expect(CotizacionVoz.desdeRespuesta('no es json').vacia, isTrue);
      expect(CotizacionVoz.desdeRespuesta('{}').vacia, isTrue);
    });

    test('busca el vidrio dicho en el catálogo', () {
      final vidrios = [m('a', 'Claro 3 mm', 3), m('b', 'Claro 6 mm', 6), m('c', 'Templado claro', 10)];
      expect(CotizacionVoz.buscarMaterial('claro de seis', vidrios)?.id, 'b');
      expect(CotizacionVoz.buscarMaterial('templado de diez', vidrios)?.id, 'c');
      expect(CotizacionVoz.buscarMaterial('espejo', vidrios), isNull);
      expect(CotizacionVoz.buscarMaterial('', vidrios), isNull);
    });

    test('la ruta lleva medidas, cliente y vidrio', () {
      final ruta = Uri.parse(
        Rutas.presupuestoDictado(medidas: '120x150x3', nombre: 'Laura Méndez', telefono: '4181234567', material: 'b'),
      );
      expect(ruta.path, Rutas.presupuestoNuevo);
      expect(ruta.queryParameters, {
        'medidas': '120x150x3',
        'nombre': 'Laura Méndez',
        'telefono': '4181234567',
        'material': 'b',
      });
    });
  });

  group('Cotización con foto de la hoja', () {
    test('lee cliente, teléfono, vidrio y medidas con nota', () {
      final r = CotizacionVoz.desdeRespuesta('''
{"transcripcion":"Sra. Ana López 418 123 4567, claro 6mm: baño 60x40, recámara 120x90 (2)",
 "cliente":"Ana López","telefono":"418-123-4567","material":"claro 6 mm","instalacion":false,
 "medidas":[{"ancho":60,"alto":40,"unidad":"cm","nota":"baño"},
            {"ancho":1.2,"alto":0.9,"piezas":2,"unidad":"m","nota":"recámara"}]}''');
      expect(r.cliente, 'Ana López');
      expect(r.telefono, '4181234567');
      expect(r.medidas, hasLength(2));
      expect(r.medidas.first.nota, 'baño');
      expect(r.medidas.last.parametro, '120x90x2');
    });

    test('el aviso a Gemini pide cliente, teléfono, vidrio y todas las medidas', () {
      for (final clave in ['"cliente"', '"telefono"', '"material"', '"medidas"', 'dudosa']) {
        expect(PromptsVoz.cotizarFoto, contains(clave));
      }
    });
  });
}
