import 'package:flutter_test/flutter_test.dart';
import 'package:vidrio_presupuestos/core/calculos/calculadora_presupuesto.dart';

/// Pruebas del motor de cálculo (Dart puro, importes en centavos).
void main() {
  const calc = CalculadoraPresupuesto();
  const sinAjustes = ParametrosCalculo();

  group('Vidrio', () {
    test('área por cantidad por precio', () {
      // 100 x 120 cm = 1.2 m²; 2 piezas; $600.00/m² -> $1,440.00
      final r = calc.calcularElemento(
          const ElementoCalculo(
              altoCm: 100, anchoCm: 120, cantidad: 2, precioM2Centavos: 60000),
          sinAjustes);
      expect(r.areaPiezaM2, closeTo(1.2, 1e-9));
      expect(r.vidrio, 144000);
      expect(r.subtotal, 144000);
    });

    test('se cobra el área mínima en piezas chicas', () {
      // 20 x 30 = 0.06 m² < 0.25 m² -> se cobran 0.25 m²
      final r = calc.calcularElemento(
          const ElementoCalculo(
              altoCm: 20, anchoCm: 30, cantidad: 1, precioM2Centavos: 60000),
          const ParametrosCalculo(areaMinimaM2: 0.25));
      expect(r.areaCobrablePiezaM2, 0.25);
      expect(r.vidrio, 15000);
    });

    test('el desperdicio se aplica sobre el área cobrable', () {
      final r = calc.calcularElemento(
          const ElementoCalculo(
              altoCm: 100, anchoCm: 100, cantidad: 1, precioM2Centavos: 50000),
          const ParametrosCalculo(desperdicioPct: 10));
      expect(r.vidrio, 55000);
    });
  });

  group('Mano de obra', () {
    ElementoCalculo e(ModoManoObra m, int tarifa) => ElementoCalculo(
        altoCm: 100,
        anchoCm: 120,
        cantidad: 2,
        precioM2Centavos: 0,
        modoManoObra: m,
        tarifaManoObraCentavos: tarifa);

    test('por pieza', () {
      expect(calc.calcularElemento(e(ModoManoObra.porPieza, 15000), sinAjustes).manoObra,
          30000);
    });
    test('por m²', () {
      expect(calc.calcularElemento(e(ModoManoObra.porM2, 10000), sinAjustes).manoObra,
          24000);
    });
    test('importe fijo', () {
      expect(calc.calcularElemento(e(ModoManoObra.fijo, 20000), sinAjustes).manoObra,
          20000);
    });
  });

  test('procesados: pulido por metro lineal y perforaciones', () {
    // Perímetro 100x50 = 3 m; 2 piezas; $15.00/ml = $90.00; 4 x $25.00 = $100.00
    final r = calc.calcularElemento(
        const ElementoCalculo(
          altoCm: 100,
          anchoCm: 50,
          cantidad: 2,
          precioM2Centavos: 0,
          pulirCantos: true,
          precioPulidoMlCentavos: 1500,
          perforaciones: 4,
          precioPerforacionCentavos: 2500,
        ),
        sinAjustes);
    expect(r.perimetroPiezaM, closeTo(3, 1e-9));
    expect(r.procesados, 19000);
  });

  test('orden completo: adicionales, margen, descuento e IVA', () {
    final r = calc.calcular(
      elementos: const [
        ElementoCalculo(
          altoCm: 100,
          anchoCm: 100,
          cantidad: 1,
          precioM2Centavos: 100000,
          accesorios: [
            AccesorioCalculo(nombre: 'Jaladera', precioCentavos: 5000, cantidad: 2)
          ],
          modoManoObra: ModoManoObra.fijo,
          tarifaManoObraCentavos: 15000,
        ),
      ],
      parametros: const ParametrosCalculo(margenPct: 10, aplicaIva: true, ivaPct: 16),
      adicionalesCentavos: const [5000],
      descuentoPct: 5,
    );
    expect(r.sumaElementos, 125000);
    expect(r.adicionales, 5000);
    expect(r.margen, 13000);
    expect(r.subtotalAntesDescuento, 143000);
    expect(r.descuento, 7150);
    expect(r.baseGravable, 135850);
    expect(r.iva, 21736);
    expect(r.total, 157586);
  });

  test('el descuento en monto nunca deja el total negativo', () {
    final r = calc.calcular(
      elementos: const [
        ElementoCalculo(altoCm: 100, anchoCm: 100, cantidad: 1, precioM2Centavos: 10000)
      ],
      parametros: sinAjustes,
      tipoDescuento: TipoDescuento.monto,
      descuentoMontoCentavos: 999999,
    );
    expect(r.descuento, 10000);
    expect(r.total, 0);
  });

  group('Validaciones', () {
    test('medidas en cero o mayores al máximo', () {
      expect(
          () => calc.calcularElemento(
              const ElementoCalculo(
                  altoCm: 0, anchoCm: 50, cantidad: 1, precioM2Centavos: 100),
              sinAjustes),
          throwsA(isA<ErrorCalculo>()));
      expect(
          CalculadoraPresupuesto.validarElemento(
              const ElementoCalculo(
                  altoCm: 401, anchoCm: 50, cantidad: 1, precioM2Centavos: 100),
              sinAjustes),
          isNotEmpty);
    });

    test('descuento máximo del empleado', () {
      String? v(TipoDescuento t, double pct, int monto, double? max) =>
          CalculadoraPresupuesto.validarDescuento(
              tipo: t,
              porcentaje: pct,
              montoCentavos: monto,
              baseCentavos: 10000,
              maximoPct: max);
      expect(v(TipoDescuento.porcentaje, 10, 0, 10), isNull);
      expect(v(TipoDescuento.porcentaje, 15, 0, 10), isNotNull);
      expect(v(TipoDescuento.porcentaje, 15, 0, null), isNull); // admin
      expect(v(TipoDescuento.monto, 0, 2000, 10), isNotNull); // 20 %
      expect(v(TipoDescuento.porcentaje, 120, 0, null), isNotNull);
    });
  });

  group('Reglas de cobro claras', () {
    test('las medidas se cobran redondeadas hacia arriba', () {
      const p = ParametrosCalculo(redondeoCm: 5);
      expect(p.medidaCobrable(92), 95);
      expect(p.medidaCobrable(95), 95); // exacta: no sube
      expect(p.medidaCobrable(95.1), 100);
      expect(const ParametrosCalculo().medidaCobrable(92.3), 92.3);
    });

    test('el redondeo cambia el área cobrable, no el área real', () {
      // 92 x 57 -> se cobra 95 x 60 = 0.57 m² a $1,000 -> $570.00
      final r = calc.calcularElemento(
          const ElementoCalculo(
              altoCm: 57, anchoCm: 92, cantidad: 1, precioM2Centavos: 100000),
          const ParametrosCalculo(redondeoCm: 5));
      expect(r.anchoCobrableCm, 95);
      expect(r.altoCobrableCm, 60);
      expect(r.areaPiezaM2, closeTo(0.5244, 1e-9));
      expect(r.areaCobrablePiezaM2, closeTo(0.57, 1e-9));
      expect(r.vidrio, 57000);
    });

    test('la explicación dice con qué medidas y m² se cobró', () {
      const p = ParametrosCalculo(redondeoCm: 5, desperdicioPct: 10);
      final r = calc.calcularElemento(
          const ElementoCalculo(
              altoCm: 57, anchoCm: 92, cantidad: 1, precioM2Centavos: 100000),
          p);
      final t = r.explicacion(p);
      expect(t, contains('95.0 × 60.0 cm'));
      expect(t, contains('+10% desp.'));
    });

    test('el resumen de reglas se lee de corrido', () {
      const p = ParametrosCalculo(redondeoCm: 5, areaMinimaM2: 0.25, desperdicioPct: 5);
      expect(p.resumenReglas(), startsWith('Medidas al múltiplo de 5 cm'));
      expect(p.resumenReglas(), contains('mínimo 0.25 m²'));
      expect(const ParametrosCalculo().resumenReglas(), startsWith('Medidas exactas'));
    });

    test('el redondeo se congela con los parámetros del presupuesto', () {
      final copia = ParametrosCalculo.desdeMapa(
          const ParametrosCalculo(redondeoCm: 10).aMapa());
      expect(copia.redondeoCm, 10);
      // Presupuestos anteriores sin el campo: medida exacta.
      expect(ParametrosCalculo.desdeMapa(const {}).redondeoCm, 0);
    });

    test('redondeo fuera de rango no es válido', () {
      expect(CalculadoraPresupuesto.validarParametros(
              const ParametrosCalculo(redondeoCm: 60)),
          isNotEmpty);
    });
  });

  group('Medidas validadas (avisos)', () {
    List<String> av(double ancho, double alto, {int precio = 60000}) =>
        CalculadoraPresupuesto.advertencias(
            ElementoCalculo(
                altoCm: alto, anchoCm: ancho, cantidad: 1, precioM2Centavos: precio),
            sinAjustes);

    test('una medida normal no avisa', () {
      expect(av(120, 100), isEmpty);
    });

    test('medida que parece escrita en metros', () {
      expect(av(1.2, 100).first, contains('metros'));
    });

    test('proporción rara (dígito de más o de menos)', () {
      expect(av(300, 20), isNotEmpty);
    });

    test('pieza enorme y precio en cero', () {
      expect(av(350, 300).any((a) => a.contains('6 m²')), isTrue);
      expect(av(100, 100, precio: 0).single, contains(r'$0'));
    });
  });

  group('Cálculo exacto (enteros, sin punto flotante)', () {
    test('desperdicio decimal y medidas con milímetros dan el centavo exacto', () {
      // 92.5 × 116 cm = 10,730 cm² = 1.073 m²; +7.5 % = 1.153475 m²;
      // × 3 piezas × $523.17 = $1,810.39
      final r = calc.calcularElemento(
          const ElementoCalculo(altoCm: 116, anchoCm: 92.5, cantidad: 3, precioM2Centavos: 52317),
          const ParametrosCalculo(desperdicioPct: 7.5));
      // 1,073,000 mm² × 3 × 52,317 × 10,750 / 10¹⁰ = 181,039.05… → 181,039
      expect(r.vidrio, 181039);
    });

    test('cantidades grandes no se desbordan ni pierden centavos', () {
      final r = calc.calcularElemento(
          const ElementoCalculo(altoCm: 400, anchoCm: 400, cantidad: 999, precioM2Centavos: 9999999),
          const ParametrosCalculo(desperdicioPct: 50));
      // 16 m² × 999 × 9,999,999 × 1.5
      expect(r.vidrio, 239759976024);
    });

    test('IVA, cargo y descuento con decimales redondean la mitad hacia arriba', () {
      final r = calc.calcular(
        elementos: const [
          ElementoCalculo(altoCm: 100, anchoCm: 100, cantidad: 1, precioM2Centavos: 10005),
        ],
        parametros: const ParametrosCalculo(margenPct: 12.5, aplicaIva: true),
        descuentoPct: 2.5,
      );
      // 10,005 + 12.5 % (1,250.625 → 1,251) = 11,256; −2.5 % (281.4 → 281)
      // = 10,975; IVA 16 % = 1,756 → total 12,731
      expect(r.margen, 1251);
      expect(r.subtotalAntesDescuento, 11256);
      expect(r.descuento, 281);
      expect(r.iva, 1756);
      expect(r.total, 12731);
    });
  });
}
