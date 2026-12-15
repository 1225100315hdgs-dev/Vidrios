import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:vidrio_presupuestos/core/calculos/calculadora_presupuesto.dart';
import 'package:vidrio_presupuestos/core/utilidades/dinero.dart';
import 'package:vidrio_presupuestos/core/utilidades/importe_letra.dart';
import 'package:vidrio_presupuestos/features/catalogo/domain/catalogo.dart';
import 'package:vidrio_presupuestos/features/catalogo/domain/tipo_vidrio.dart';
import 'package:vidrio_presupuestos/features/catalogo/presentation/catalogo_pantalla.dart';
import 'package:vidrio_presupuestos/features/galeria/domain/trabajo.dart';
import 'package:vidrio_presupuestos/features/inicio/presentation/inicio_pantalla.dart';
import 'package:vidrio_presupuestos/features/presupuestos/domain/presupuesto.dart';
import 'package:vidrio_presupuestos/features/presupuestos/domain/venta.dart';
import 'package:vidrio_presupuestos/features/presupuestos/presentation/medida_visual.dart';
import 'package:vidrio_presupuestos/features/presupuestos/presentation/resumen_cotizacion.dart';

MaterialCatalogo m(String id, String nombre,
        {String categoria = 'Vidrio', String tipo = '', bool activo = true}) =>
    MaterialCatalogo(
      id: id,
      nombre: nombre,
      categoria: categoria,
      tipoVidrio: tipo,
      grosorMm: 6,
      precioCentavos: 60000,
      activo: activo,
      actualizadoEn: DateTime(2026, 12, 1),
    );

void main() {
  group('Tipo visual del vidrio', () {
    test('se deduce del nombre, tipo y categoría', () {
      expect(TipoVisual.de(m('1', 'Claro')), TipoVisual.claro);
      expect(TipoVisual.de(m('2', 'Templado claro')), TipoVisual.templado);
      expect(TipoVisual.de(m('3', 'Inastillable 3+3')), TipoVisual.laminado);
      expect(TipoVisual.de(m('4', 'Luna', categoria: 'Espejo')), TipoVisual.espejo);
      expect(TipoVisual.de(m('5', 'Satinado')), TipoVisual.esmerilado);
      expect(TipoVisual.de(m('6', 'Filtrasol bronce')), TipoVisual.tintado);
      expect(TipoVisual.de(m('7', 'Perfil', categoria: 'Aluminio')), TipoVisual.otro);
      expect(TipoVisual.tono(m('8', 'Filtrasol bronce')), 'bronce');
      expect(TipoVisual.tono(m('9', 'Luna', categoria: 'Espejo')), 'espejo');
    });
  });

  group('Filtro del catálogo', () {
    final todos = [
      m('a', 'Claro'),
      m('b', 'Templado claro'),
      m('c', 'Espejo biselado', categoria: 'Espejo'),
      m('d', 'Viejo', activo: false),
    ];

    test('búsqueda sin acentos y sin inactivos para el empleado', () {
      expect(filtrarCatalogo(todos, consulta: 'TEMPLADO').map((x) => x.id), ['b']);
      expect(filtrarCatalogo(todos, consulta: '').length, 3);
      expect(filtrarCatalogo(todos, consulta: '', incluirInactivos: true).length, 4);
    });

    test('chips de tipo y favoritos', () {
      expect(filtrarCatalogo(todos, consulta: '', filtro: 'espejo').map((x) => x.id),
          ['c']);
      expect(
          filtrarCatalogo(todos, consulta: '', filtro: 'favoritos', favoritos: {'a'})
              .map((x) => x.id),
          ['a']);
    });
  });

  group('Ventas por mes para la gráfica', () {
    Venta v(int total, DateTime fecha, {bool cancelada = false}) => Venta(
          id: '$total',
          folio: 'VP',
          clienteNombre: 'X',
          totalCentavos: total,
          pagadoCentavos: 0,
          estado: cancelada ? EstadoVenta.cancelada : EstadoVenta.registrada,
          fecha: fecha,
        );

    test('6 meses, del más antiguo al actual, sin canceladas', () {
      final serie = VentasMensuales.calcular([
        v(10000, DateTime(2026, 12, 3)),
        v(5000, DateTime(2026, 12, 9)),
        v(7000, DateTime(2026, 10, 1)),
        v(99999, DateTime(2026, 11, 2), cancelada: true),
        v(1, DateTime(2026, 1, 1)), // fuera del rango
      ], DateTime(2026, 12, 10));
      expect(serie.map((e) => e.mes.month), [7, 8, 9, 10, 11, 12]);
      expect(serie.map((e) => e.centavos), [0, 0, 0, 7000, 0, 15000]);
    });

    test('cruza el cambio de año', () {
      final serie = VentasMensuales.calcular(const [], DateTime(2027, 2, 1));
      expect(serie.first.mes, DateTime(2026, 9));
      expect(serie.last.mes, DateTime(2027, 2));
    });
  });

  group('Fotos de la galería', () {
    test('se reducen a los límites de Firestore', () {
      // Imagen grande con ruido para que no comprima tanto.
      final foto = img.Image(width: 1600, height: 1200);
      for (final p in foto) {
        p
          ..r = (p.x * 7 + p.y * 13) % 256
          ..g = (p.x * p.y) % 256
          ..b = (p.y * 3) % 256;
      }
      final original = Uint8List.fromList(img.encodeJpg(foto, quality: 95));
      final r = ProcesadorFoto.preparar(original)!;
      expect(r.completa.length, lessThanOrEqualTo(ProcesadorFoto.maxCompletaBytes));
      expect(r.miniatura.length, lessThanOrEqualTo(ProcesadorFoto.maxMiniaturaBytes));
      final mini = img.decodeImage(r.miniatura)!;
      expect(mini.width, lessThanOrEqualTo(360));
    });

    test('bytes que no son imagen devuelven null', () {
      expect(ProcesadorFoto.preparar(Uint8List.fromList([1, 2, 3])), isNull);
    });
  });

  group('Moneda', () {
    tearDown(() => Dinero.moneda = Moneda.mxn);

    test('pesos por omisión y dólares al cambiar', () {
      expect(Dinero.formatear(144803), r'$1,448.03');
      Dinero.moneda = Moneda.usd;
      expect(Dinero.formatear(144803), r'US$1,448.03');
      expect(ImporteLetra.desdeCentavos(100),
          'UN DÓLAR 00/100 USD');
      expect(ImporteLetra.desdeCentavos(144803, moneda: Moneda.mxn),
          'MIL CUATROCIENTOS CUARENTA Y OCHO PESOS 03/100 M.N.');
    });

    test('códigos desconocidos caen en MXN', () {
      expect(Moneda.desdeCodigo('EUR'), Moneda.mxn);
      expect(Moneda.desdeCodigo('USD'), Moneda.usd);
    });
  });

  test('calculadora visual: m² de la pieza', () {
    expect(MedidaVisual.areaM2(120, 100), closeTo(1.2, 1e-9));
    expect(MedidaVisual.areaM2(null, 100), isNull);
    expect(MedidaVisual.areaM2(0, 100), isNull);
  });

  test('las fotos de la medida viajan con la pieza', () {
    const e = ElementoPresupuesto(
      id: 'e1',
      nombre: 'Ventana',
      materialNombre: 'Claro',
      tipoVidrio: 'Claro',
      grosorMm: 6,
      altoCm: 100,
      anchoCm: 120,
      cantidad: 1,
      precioM2Centavos: 60000,
      fotos: ['f1', 'f2'],
    );
    final copia = ElementoPresupuesto.desdeMapa(e.aMapa());
    expect(copia.fotos, ['f1', 'f2']);
    expect(e.copyWith(nombre: 'Otra').fotos, ['f1', 'f2']);
    // Presupuestos anteriores sin el campo siguen funcionando.
    expect(ElementoPresupuesto.desdeMapa(e.aMapa()..remove('fotos')).fotos, isEmpty);
  });

  group('Precio por m² y hoja de medidas', () {
    const pieza = ElementoPresupuesto(
      id: 'e1',
      nombre: 'Ventana',
      materialId: 'a',
      materialNombre: 'Claro',
      altoCm: 100,
      anchoCm: 120,
      cantidad: 1,
      precioM2Centavos: 60000,
    );

    test('el precio especial se guarda y no lo pisa el catálogo', () {
      final especial = pieza.conPrecioM2(55000, especial: true);
      expect(ElementoPresupuesto.desdeMapa(especial.aMapa()).precioEspecial, isTrue);
      final catalogo = [m('a', 'Claro')];
      // m('a') cuesta 60000: la pieza normal coincide, la especial se respeta.
      expect(preciosDistintosAlCatalogo([pieza], catalogo), isEmpty);
      expect(preciosDistintosAlCatalogo([especial], catalogo), isEmpty);
      final vieja = pieza.conPrecioM2(50000);
      expect(preciosDistintosAlCatalogo([vieja], catalogo), {'e1': 60000});
    });

    test('las fotos de la hoja del cliente viajan con la cotización', () {
      final p = Presupuesto(
        id: 'p1',
        folio: 'VP-1',
        fecha: DateTime(2026, 12, 12),
        estado: EstadoPresupuesto.borrador,
        cliente: const {'id': 'c1', 'nombre': 'Ana', 'telefono': '4181234567'},
        negocio: const {},
        tipoTrabajo: TipoTrabajo.ventanas,
        elementos: const [pieza],
        parametros: const ParametrosCalculo(),
        creadoPor: 'u1',
        actualizadoEn: DateTime(2026, 12, 12),
        fotosHoja: const ['h1', 'h2'],
      );
      expect(Presupuesto.desdeMapa('p1', p.aMapa()).fotosHoja, ['h1', 'h2']);
      expect(p.copyWith(folio: 'VP-2').fotosHoja, ['h1', 'h2']);
      // Cotizaciones anteriores sin el campo siguen funcionando.
      expect(Presupuesto.desdeMapa('p1', p.aMapa()..remove('fotosHoja')).fotosHoja,
          isEmpty);
    });
  });
}
