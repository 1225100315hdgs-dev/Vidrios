import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:vidrio_presupuestos/core/calculos/calculadora_presupuesto.dart';
import 'package:vidrio_presupuestos/features/cobros/domain/cobro.dart';
import 'package:vidrio_presupuestos/features/inventario/domain/inventario.dart';
import 'package:vidrio_presupuestos/features/pagos/domain/pago.dart';
import 'package:vidrio_presupuestos/features/pagos/presentation/cobro_widgets.dart';
import 'package:vidrio_presupuestos/features/portal/domain/portal.dart';
import 'package:vidrio_presupuestos/features/presupuestos/domain/presupuesto.dart';
import 'package:vidrio_presupuestos/features/reportes/domain/reportes.dart';
import 'package:vidrio_presupuestos/features/taller/domain/optimizador_cortes.dart';
import 'package:vidrio_presupuestos/features/trabajo/domain/seguimiento.dart';

void main() {
  ElementoPresupuesto pieza(String id, double ancho, double alto, {int cantidad = 1, String material = 'Claro'}) =>
      ElementoPresupuesto(
        id: id,
        nombre: 'Ventana $id',
        materialNombre: material,
        grosorMm: 6,
        altoCm: alto,
        anchoCm: ancho,
        cantidad: cantidad,
        precioM2Centavos: 60000,
      );

  Presupuesto p(
    String id,
    EstadoPresupuesto estado, {
    DateTime? fecha,
    List<ElementoPresupuesto>? elementos,
    String autor = 'Hugo',
  }) => Presupuesto(
    id: id,
    folio: 'VP-$id',
    fecha: fecha ?? DateTime(2026, 12, 1),
    estado: estado,
    cliente: const {'id': 'c1', 'nombre': 'Ana López', 'telefono': '4181234567'},
    negocio: const {},
    tipoTrabajo: TipoTrabajo.ventanas,
    elementos: elementos ?? [pieza('a', 120, 100)],
    parametros: const ParametrosCalculo(),
    creadoPor: 'u1',
    creadoPorNombre: autor,
    actualizadoEn: DateTime(2026, 12, 1),
  );

  group('Optimizador de cortes', () {
    bool sinTraslapes(PlanCorte plan) {
      for (final h in plan.hojas) {
        for (final a in h.piezas) {
          if (a.x < -1e-6 || a.y < -1e-6) return false;
          if (a.x + a.ancho > h.anchoCm + 1e-6 || a.y + a.alto > h.altoCm + 1e-6) return false;
          for (final b in h.piezas) {
            if (identical(a, b)) continue;
            if (a.x < b.x + b.ancho - 1e-6 &&
                b.x < a.x + a.ancho - 1e-6 &&
                a.y < b.y + b.alto - 1e-6 &&
                b.y < a.y + a.alto - 1e-6) {
              return false;
            }
          }
        }
      }
      return true;
    }

    test('4 piezas de 120×90 caben en una hoja de 180×260 girándolas', () {
      final plan = OptimizadorCortes.optimizar(
        'Claro 6',
        [for (var i = 0; i < 4; i++) PiezaCorte(etiqueta: 'V$i', anchoCm: 120, altoCm: 90)],
        hojaAncho: 180,
        hojaAlto: 260,
      );
      expect(plan.hojas, hasLength(1));
      expect(plan.totalPiezas, 4);
      expect(sinTraslapes(plan), isTrue);
    });

    test('sin girar se necesitan más hojas', () {
      final piezas = [for (var i = 0; i < 4; i++) PiezaCorte(etiqueta: 'V$i', anchoCm: 120, altoCm: 90)];
      final conGiro = OptimizadorCortes.optimizar('x', piezas, hojaAncho: 180, hojaAlto: 260);
      final sinGiro = OptimizadorCortes.optimizar('x', piezas, hojaAncho: 180, hojaAlto: 260, permitirGiro: false);
      expect(sinGiro.hojas.length, greaterThan(conGiro.hojas.length));
      expect(sinGiro.hojas.expand((h) => h.piezas).every((c) => !c.girada), isTrue);
    });

    test('las piezas más grandes que la hoja se reportan aparte', () {
      final plan = OptimizadorCortes.optimizar(
        'x',
        const [PiezaCorte(etiqueta: 'enorme', anchoCm: 300, altoCm: 300)],
        hojaAncho: 180,
        hojaAlto: 260,
      );
      expect(plan.hojas, isEmpty);
      expect(plan.noCaben.single.etiqueta, 'enorme');
    });

    test('nunca encima ni fuera de la hoja, y no se pierden piezas', () {
      final azar = Random(42);
      for (var vuelta = 0; vuelta < 100; vuelta++) {
        final piezas = [
          for (var i = 0; i < 15; i++)
            PiezaCorte(etiqueta: 'p$i', anchoCm: 10 + azar.nextDouble() * 170, altoCm: 10 + azar.nextDouble() * 250),
        ];
        final plan = OptimizadorCortes.optimizar(
          'x',
          piezas,
          hojaAncho: 180,
          hojaAlto: 260,
          separacionCm: vuelta.isEven ? 0 : 0.3,
        );
        expect(sinTraslapes(plan), isTrue);
        expect(plan.totalPiezas + plan.noCaben.length, 15);
        expect(plan.aprovechamiento, inInclusiveRange(0, 1));
      }
    });

    test('desde una cotización agrupa por material y respeta la cantidad', () {
      final cot = p(
        'a',
        EstadoPresupuesto.aceptado,
        elementos: [
          pieza('a', 120, 90, cantidad: 3),
          pieza('b', 60, 40, material: 'Espejo'),
        ],
      );
      final planes = OptimizadorCortes.desdePresupuesto(cot, hojaAncho: 180, hojaAlto: 260);
      expect(planes.map((x) => x.material), containsAll(['Claro 6 mm', 'Espejo 6 mm']));
      expect(planes.firstWhere((x) => x.material.startsWith('Claro')).totalPiezas, 3);
      final texto = OptimizadorCortes.texto(planes, folio: 'VP-1');
      expect(texto, startsWith('Plan de corte VP-1'));
      expect(texto, contains('Hoja 1:'));
    });
  });

  group('Reportes', () {
    final ahora = DateTime(2026, 12, 15);

    test('totales, tasa de aprobación y ticket promedio', () {
      final r = Reporte.calcular(
        [
          p('1', EstadoPresupuesto.aceptado, fecha: DateTime(2026, 12, 2)),
          p('2', EstadoPresupuesto.aceptado, fecha: DateTime(2026, 12, 3), autor: 'Luis'),
          p('3', EstadoPresupuesto.rechazado, fecha: DateTime(2026, 12, 4)),
          p('4', EstadoPresupuesto.enviado, fecha: DateTime(2026, 12, 5)),
          p('5', EstadoPresupuesto.borrador, fecha: DateTime(2026, 12, 5)), // no cuenta
          p('6', EstadoPresupuesto.aceptado, fecha: DateTime(2026, 10, 1)), // fuera del mes
        ],
        PeriodoReporte.mes,
        ahora,
      );
      expect(r.cotizaciones, 4);
      expect(r.aprobadas, 2);
      expect(r.rechazadas, 1);
      expect(r.tasaAprobacion, closeTo(2 / 3, 1e-9));
      expect(r.ticketPromedio, r.aprobadoCentavos ~/ 2);
      expect(r.porEmpleado.map((f) => f.nombre), containsAll(['Hugo', 'Luis']));
      expect(r.porMaterial.single.nombre, 'Claro 6 mm');
      expect(r.porMaterial.single.m2, closeTo(2.4, 1e-9));
      expect(r.motivosRechazo.values.single, 1);
    });

    test('meses del periodo aunque no tengan datos', () {
      final r = Reporte.calcular([], PeriodoReporte.tresMeses, ahora);
      expect(r.porMes.map((m) => m.$1), ['2026-10', '2026-11', '2026-12']);
      expect(Reporte.etiquetaMes('2026-12'), 'Dic 26');
      expect(r.tasaAprobacion, 0);
    });

    test('CSV con una fila por cotización del periodo', () {
      final filas = Reporte.filasCsv(
        [
          p('1', EstadoPresupuesto.aceptado, fecha: DateTime(2026, 12, 2)),
          p('2', EstadoPresupuesto.aceptado, fecha: DateTime(2025, 1, 2)),
        ],
        PeriodoReporte.anio,
        ahora,
      );
      expect(filas, hasLength(1));
      expect(filas.single.length, Reporte.encabezadosCsv.length);
      expect(filas.single.first, 'VP-1');
      expect(filas.single[1], '2026-12-02');
    });
  });

  group('Inventario', () {
    ArticuloInventario a(String n, double cant, double min) => ArticuloInventario(
      nombre: n,
      categoria: CategoriaInventario.vidrio,
      unidad: 'hojas',
      cantidad: cant,
      minimo: min,
    );

    test('por agotarse, agotado y orden', () {
      final lista = ArticuloInventario.ordenar([a('Bien', 10, 2), a('Poco', 2, 2), a('Nada', 0, 2)]);
      expect(lista.map((x) => x.nombre), ['Nada', 'Poco', 'Bien']);
      expect(a('Sin mínimo', 1, 0).porAgotarse, isFalse);
      expect(a('x', 2.5, 0).existencia, '2.50 hojas');
    });

    test('pedido al proveedor solo con lo que falta', () {
      final texto = ArticuloInventario.pedidoProveedor([
        a('Claro 6', 1, 3),
        a('Espejo 4', 10, 2),
      ], negocio: 'Vidriería Cristal');
      expect(texto, startsWith('Pedido de Vidriería Cristal:'));
      expect(texto, contains('Claro 6: 5 hojas'));
      expect(texto, isNot(contains('Espejo')));
      expect(ArticuloInventario.pedidoProveedor([a('ok', 10, 2)]), isEmpty);
    });
  });

  group('Cobros y anticipos', () {
    const datos = DatosCobro(
      ligaPago: 'https://link.mercadopago.com.mx/vidrieria',
      banco: 'BBVA',
      titular: 'Vidriería Cristal',
      clabe: '012180001234567891',
      porcentajeAnticipo: 50,
    );

    test('anticipo redondeado a pesos', () {
      expect(datos.anticipoCentavos(450000), 225000);
      expect(datos.anticipoCentavos(100050), 50100); // $500.25 → $501
    });

    test('validaciones', () {
      expect(DatosCobro.ligaValida('https://mpago.la/abc'), isTrue);
      expect(DatosCobro.ligaValida('http://inseguro.com'), isFalse);
      expect(DatosCobro.ligaValida(''), isTrue);
      expect(DatosCobro.clabeValida('012 180 001234567891'), isTrue);
      expect(DatosCobro.clabeValida('123'), isFalse);
      expect(const DatosCobro().configurado, isFalse);
    });

    test('mensaje con monto, liga y datos de transferencia', () {
      final m = datos.mensajeAnticipo(
        cliente: 'Ana López',
        folio: 'VP-9',
        totalCentavos: 450000,
        negocio: 'Vidriería Cristal',
      );
      expect(m, startsWith('Hola Ana,'));
      expect(m, contains('https://link.mercadopago.com.mx/vidrieria'));
      expect(m, contains('CLABE: 012180001234567891'));
      expect(m, contains('Concepto: VP-9'));
      expect(m, endsWith('— Vidriería Cristal'));
      expect(DatosCobro.desdeMapa(datos.aMapa()).clabe, datos.clabe);
    });
  });

  group('Resumen de cobros', () {
    final ahora = DateTime(2026, 12, 17);
    AvisoPago pago(String id, int monto, EstadoPago estado, DateTime fecha, {int total = 300000}) => AvisoPago(
      presupuestoId: id,
      clienteId: 'c1',
      folio: 'VP-$id',
      montoCentavos: monto,
      totalCentavos: total,
      metodo: MetodoPago.transferencia,
      entrega: Entrega.recoger,
      estado: estado,
      avisadoEn: fecha,
      revisadoEn: fecha,
    );

    test('suma lo cobrado del mes, lo que falta revisar y lo que se debe', () {
      final r = ResumenCobros.calcular([
        pago('1', 150000, EstadoPago.confirmado, ahora),
        pago('2', 300000, EstadoPago.confirmado, ahora),
        pago('3', 100000, EstadoPago.confirmado, DateTime(2026, 11, 3)),
        pago('4', 50000, EstadoPago.avisado, ahora),
        pago('5', 80000, EstadoPago.rechazado, ahora),
      ], ahora);
      expect(r.cobradoMesCentavos, 450000);
      expect(r.pagosMes, 2);
      expect(r.porRevisar, 1);
      expect(r.porRevisarCentavos, 50000);
      // Restan 1,500 del pago 1 y 2,000 del pago 3 (del mes pasado).
      expect(r.porCobrarCentavos, 350000);
    });

    test('detecta al momento los pagos nuevos o que cambiaron', () {
      final avisado = pago('7', 150000, EstadoPago.avisado, ahora);
      var (cambios, vistos) = CambiosPago.detectar({}, [avisado]);
      expect(cambios.single.antes, isNull);
      // Sin cambios no se vuelve a avisar.
      (cambios, vistos) = CambiosPago.detectar(vistos, [avisado]);
      expect(cambios, isEmpty);
      // La vidriería lo confirma: el cliente se entera.
      (cambios, vistos) = CambiosPago.detectar(vistos, [pago('7', 150000, EstadoPago.confirmado, ahora)]);
      expect(cambios.single.aviso.estado, EstadoPago.confirmado);
      expect(cambios.single.antes, EstadoPago.avisado);
    });

    test('etiqueta del pago en las listas', () {
      expect(SituacionPago.de(null), isNull);
      expect(SituacionPago.de(pago('1', 150000, EstadoPago.avisado, ahora)), SituacionPago.porRevisar);
      expect(SituacionPago.de(pago('1', 150000, EstadoPago.confirmado, ahora)), SituacionPago.anticipo);
      expect(SituacionPago.de(pago('1', 300000, EstadoPago.confirmado, ahora)), SituacionPago.pagado);
      expect(SituacionPago.de(pago('1', 300000, EstadoPago.rechazado, ahora)), SituacionPago.rechazado);
    });

    test('la tarjeta toma el banco por la CLABE o por el nombre', () {
      expect(BancoMx.de(clabe: '012180001234567891')!.nombre, 'BBVA');
      expect(BancoMx.de(clabe: '072 180 00123456789 1')!.nombre, 'Banorte');
      expect(BancoMx.de(clabe: '638180000123456789')!.nombre, 'Nu');
      expect(BancoMx.de(nombre: 'Citibanamex')!.nombre, 'Banamex');
      expect(BancoMx.de(nombre: 'Banco Azteca')!.codigo, '127');
      // La CLABE manda aunque el nombre diga otro banco.
      expect(BancoMx.de(clabe: '014180001234567891', nombre: 'BBVA')!.nombre, 'Santander');
      expect(BancoMx.de(clabe: '999', nombre: 'Banco desconocido'), isNull);
    });

    test('CLABE en grupos para leerla', () {
      expect(clabeAgrupada('012180001234567891'), '012 180 00123456789 1');
      expect(clabeAgrupada('123'), '123');
    });
  });

  group('Portal del cliente', () {
    test('token aleatorio de 24 caracteres', () {
      final t = Portal.nuevoToken(Random(1));
      expect(Portal.tokenValido(t), isTrue);
      expect(Portal.nuevoToken(Random(2)), isNot(t));
      expect(Portal.tokenValido('corto'), isFalse);
      expect(Portal.url(t), endsWith('/c.html?t=$t'));
    });

    test('datos públicos sin teléfono ni dirección del cliente', () {
      final d = Portal.datos(
        p: p('a', EstadoPresupuesto.enviado),
        negocioId: 'n1',
        negocioNombre: 'Vidriería Cristal',
        negocioTelefono: '4181265614',
        etapa: EtapaTrabajo.cotizado,
        aFecha: (f) => f.toIso8601String(),
        ahoraServidor: 'AHORA',
      );
      expect(d['negocioId'], 'n1');
      expect(d['clienteNombre'], 'Ana López');
      expect(d.toString(), isNot(contains('4181234567')));
      expect((d['partidas'] as List).single['medidas'], '120.0 × 100.0 cm');
      expect(d['totalCentavos'], greaterThan(0));
      expect(d['anticipoCentavos'], 0);
      expect(d['actualizadoEn'], 'AHORA');
    });

    test('mensaje con el enlace', () {
      final m = Portal.mensaje(cliente: 'Ana López', folio: 'VP-1', url: 'https://x.web.app/c.html?t=abc');
      expect(m, startsWith('Hola Ana,'));
      expect(m, contains('https://x.web.app/c.html?t=abc'));
    });
  });
}
