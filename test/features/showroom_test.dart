import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vidrio_presupuestos/core/calculos/calculadora_presupuesto.dart';
import 'package:vidrio_presupuestos/core/theme/app_theme.dart';
import 'package:vidrio_presupuestos/core/theme/iconos.dart';
import 'package:vidrio_presupuestos/core/theme/showroom.dart';
import 'package:vidrio_presupuestos/core/utilidades/fechas.dart';
import 'package:vidrio_presupuestos/core/widgets/acciones.dart';
import 'package:vidrio_presupuestos/core/widgets/avance.dart';
import 'package:vidrio_presupuestos/core/widgets/comunes.dart';
import 'package:vidrio_presupuestos/core/widgets/encabezado.dart';
import 'package:vidrio_presupuestos/core/widgets/medalla.dart';
import 'package:vidrio_presupuestos/core/widgets/pieza.dart';
import 'package:vidrio_presupuestos/core/widgets/piezas_tabla.dart';
import 'package:vidrio_presupuestos/features/pagos/data/pagos_repositorio.dart';
import 'package:vidrio_presupuestos/features/pagos/domain/pago.dart';
import 'package:vidrio_presupuestos/features/pagos/presentation/pago_tarjetas.dart';
import 'package:vidrio_presupuestos/features/presupuestos/data/presupuestos_repositorio.dart';
import 'package:vidrio_presupuestos/features/presupuestos/domain/presupuesto.dart';
import 'package:vidrio_presupuestos/features/presupuestos/presentation/tarjeta_cotizacion.dart';

Presupuesto cotizacion({
  String folio = 'VP-2026-0042',
  String cliente = 'Ana López',
  EstadoPresupuesto estado = EstadoPresupuesto.enviado,
  List<ElementoPresupuesto> elementos = const [],
}) => Presupuesto(
  id: '1',
  folio: folio,
  fecha: DateTime(2027, 2),
  estado: estado,
  cliente: {'nombre': cliente},
  negocio: const {'nombre': 'Vidrios Centro'},
  creadoPor: 'u1',
  actualizadoEn: DateTime(2027, 2),
  tipoTrabajo: TipoTrabajo.ventanas,
  elementos: elementos,
  parametros: const ParametrosCalculo(),
);

ElementoPresupuesto pieza(String nombre, double ancho, double alto, [int cantidad = 1]) => ElementoPresupuesto(
  id: nombre,
  nombre: nombre,
  anchoCm: ancho,
  altoCm: alto,
  cantidad: cantidad,
  precioM2Centavos: 0,
);

Widget app(Widget hijo, {ThemeData? tema, double escala = 1, double ancho = 390}) => MaterialApp(
  theme: tema ?? AppTheme.lightTheme,
  home: MediaQuery(
    data: MediaQueryData(size: Size(ancho, 844), textScaler: TextScaler.linear(escala)),
    child: Scaffold(
      body: Center(
        child: SizedBox(
          width: ancho - 32,
          child: SingleChildScrollView(child: hijo),
        ),
      ),
    ),
  ),
);

void main() {
  group('Piezas en 3D', () {
    test('hay piezas de cada familia y todas saben dónde queda su frente', () {
      for (final t in TipoVano.values) {
        for (final hojas in [1, 2, 3, 4]) {
          final v = Vano(120, 120, hojas: hojas, tipo: t);
          expect(tablaPiezas, contains(Piezas3D.imagen(v)), reason: '$t $hojas');
          expect(Piezas3D.imagen(v), startsWith(Piezas3D.familia(v)), reason: '$t $hojas');
        }
      }
      for (final e in tablaPiezas.entries) {
        final f = e.value.frente;
        expect(f.width > 0 && f.height > 0, isTrue, reason: e.key);
        expect(f.left >= 0 && f.top >= 0 && f.right <= 1 && f.bottom <= 1, isTrue, reason: e.key);
      }
    });

    test('se elige la de proporción más parecida', () {
      expect(Piezas3D.imagen(const Vano(140, 100, hojas: 2)), 'ventana2_140');
      expect(Piezas3D.imagen(const Vano(88, 100, hojas: 2)), 'ventana2_85');
      expect(Piezas3D.imagen(const Vano(90, 210, tipo: TipoVano.puerta)), startsWith('puerta1_'));
      expect(Piezas3D.imagen(const Vano(200, 100, tipo: TipoVano.espejo)), 'espejo_200');
    });

    test('se ven a la misma escala: el doble de medida, el doble de grande', () {
      final chica = Piezas3D.vista(const Vano(100, 100, tipo: TipoVano.hoja));
      final grande = Piezas3D.vista(const Vano(200, 200, tipo: TipoVano.hoja));
      expect(grande.ancho, closeTo(chica.ancho * 2, 1e-9));
      expect(grande.alto, closeTo(chica.alto * 2, 1e-9));
    });
  });

  group('Acomodo a escala', () {
    void dentroYSinEncimarse(List<Rect> r, Size area) {
      for (var i = 0; i < r.length; i++) {
        expect(r[i].left, greaterThanOrEqualTo(-0.01));
        expect(r[i].top, greaterThanOrEqualTo(-0.01));
        expect(r[i].right, lessThanOrEqualTo(area.width + 0.01));
        expect(r[i].bottom, lessThanOrEqualTo(area.height + 0.01));
        for (var j = i + 1; j < r.length; j++) {
          expect(r[i].deflate(0.01).overlaps(r[j].deflate(0.01)), isFalse);
        }
      }
    }

    test('caben en la sala, no se enciman y todas usan la misma escala', () {
      const area = Size(300, 160);
      const vanos = [Vano(150, 120), Vano(150, 120), Vano(90, 60), Vano(60, 210), Vano(300, 220)];
      for (final centrado in [false, true]) {
        for (var n = 1; n <= vanos.length; n++) {
          final lista = vanos.take(n).toList();
          final r = acomodarVanos(lista, area, centrado: centrado);
          expect(r, hasLength(n));
          dentroYSinEncimarse(r, area);
          final escala = r.first.width / lista.first.ancho;
          for (var i = 0; i < n; i++) {
            expect(r[i].width / lista[i].ancho, closeTo(escala, 1e-9));
            expect(r[i].height / lista[i].alto, closeTo(escala, 1e-9));
          }
        }
      }
    });

    test('la última fila se apoya en el piso', () {
      final r = acomodarVanos(const [Vano(100, 100), Vano(80, 40)], const Size(200, 90));
      expect(r.map((x) => x.bottom).reduce((a, b) => a > b ? a : b), closeTo(90, 1e-9));
    });

    test('sin piezas o sin espacio no dibuja nada', () {
      expect(acomodarVanos(const [], const Size(100, 100)), isEmpty);
      expect(acomodarVanos(const [Vano(1, 1)], Size.zero), isEmpty);
    });
  });

  group('La cotización en el showroom', () {
    test('el canto avanza del borrador a la aprobada y cada estado tiene su color', () {
      for (final b in Brightness.values) {
        final k = Showroom.desde(b);
        expect(PiezasCotizacion.canto(EstadoPresupuesto.aceptado, k), k.exito.canto);
        expect(PiezasCotizacion.canto(EstadoPresupuesto.enviado, k), k.info.canto);
        expect(PiezasCotizacion.canto(EstadoPresupuesto.pendiente, k), k.advertencia.canto);
        expect(PiezasCotizacion.canto(EstadoPresupuesto.rechazado, k), k.peligro.canto);
      }
      final camino = [
        EstadoPresupuesto.borrador,
        EstadoPresupuesto.pendiente,
        EstadoPresupuesto.enviado,
        EstadoPresupuesto.aceptado,
      ].map(PiezasCotizacion.avance).toList();
      for (var i = 1; i < camino.length; i++) {
        expect(camino[i], greaterThan(camino[i - 1]));
      }
      expect(camino.last, 1);
    });

    test('las piezas llevan su medida, su cantidad y su tipo', () {
      final elementos = [pieza('Ventana', 150, 120, 2), pieza('Espejo de baño', 90, 60), pieza('Sin medida', 0, 60)];
      final v = PiezasCotizacion.vanos(elementos, TipoTrabajo.ventanas);
      expect(v, hasLength(3));
      expect(v[0].ancho, 150);
      expect(v[0].hojas, 2);
      expect(v[2].tipo, TipoVano.espejo);
      expect(PiezasCotizacion.vano(90, 210, TipoTrabajo.puertas).tipo, TipoVano.puerta);
      expect(PiezasCotizacion.vanos(elementos, TipoTrabajo.ventanas, maximo: 1), hasLength(1));
    });

    test('la pieza de la tarjeta es la más grande, o una típica si no hay medidas', () {
      final p = cotizacion(elementos: [pieza('Chica', 60, 60), pieza('Grande', 200, 150)]);
      expect(PiezasCotizacion.principal(p).ancho, 200);
      for (final t in TipoTrabajo.values) {
        expect(tablaPiezas, contains(Piezas3D.imagen(PiezasCotizacion.tipica(t))), reason: t.name);
      }
      expect(PiezasCotizacion.principal(cotizacion()), PiezasCotizacion.tipica(TipoTrabajo.ventanas));
    });

    testWidgets('la tarjeta muestra cliente, importe y estado, también con letra grande', (tester) async {
      for (final (escala, ancho) in [(1.0, 390.0), (1.6, 390.0), (1.3, 320.0)]) {
        var tocada = false;
        await tester.pumpWidget(
          app(
            TarjetaCotizacion(cotizacion(cliente: 'Constructora Ramírez'), onTap: () => tocada = true),
            escala: escala,
            ancho: ancho,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Constructora Ramírez'), findsOneWidget);
        expect(find.text('Enviada'), findsOneWidget);
        expect(find.textContaining(r'$'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byType(TarjetaCotizacion));
        expect(tocada, isTrue);
      }
    });
  });

  test('fechas cercanas en palabras', () {
    final hoy = DateTime(2027, 2, 18, 9);
    expect(Fechas.cercana(DateTime(2027, 2, 18, 23), hoy).toLowerCase(), 'hoy');
    expect(Fechas.cercana(DateTime(2027, 2, 17, 1), hoy).toLowerCase(), 'ayer');
    expect(Fechas.cercana(DateTime(2027, 2, 3), hoy), contains('3'));
  });

  group('Hojas', () {
    testWidgets('el encabezado y sus cifras se leen y las acciones responden al toque', (tester) async {
      var tocado = 0;
      await tester.pumpWidget(
        app(
          Column(
            children: [
              const Encabezado(
                pieza: 'cancel_80',
                titulo: 'Trabajos',
                subtitulo: 'Del corte a la instalación',
                datos: [Dato('12', 'En proceso'), Dato('3', 'Terminados')],
              ),
              const Seccion(titulo: 'Datos', enHoja: true, child: Text('Ana')),
              PanelAcciones(
                columnas: 2,
                hijos: [
                  Accion(
                    key: const Key('accion'),
                    icono: Iconos.herramienta,
                    texto: 'Herramientas',
                    onTap: () => tocado++,
                  ),
                ],
              ),
              HojaFilas(
                hijos: [FilaMenu(key: const Key('fila'), icono: Iconos.pagos, titulo: 'Cobros', onTap: () => tocado++)],
              ),
            ],
          ),
          tema: AppTheme.darkTheme,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Trabajos'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('Terminados'), findsOneWidget);
      // Los títulos van como se escriben, sin mayúsculas forzadas.
      expect(find.text('Datos'), findsOneWidget);
      await tester.tap(find.byKey(const Key('accion')));
      await tester.tap(find.byKey(const Key('fila')));
      await tester.pumpAndSettle();
      expect(tocado, 2);
      expect(tester.takeException(), isNull);
    });

    testWidgets('la medalla solo lleva avance mientras no se gana', (tester) async {
      await tester.pumpWidget(app(const Medalla(icono: Iconos.trofeo, ganada: false, avance: 0.4)));
      await tester.pumpAndSettle();
      expect(find.byType(Avance), findsOneWidget);
      await tester.pumpWidget(app(const Medalla(icono: Iconos.trofeo, avance: 1)));
      await tester.pumpAndSettle();
      expect(find.byType(Avance), findsNothing);
    });

    testWidgets('el recorrido dice cuándo pasó cada paso, no los que faltan', (tester) async {
      await tester.pumpWidget(
        app(
          const FilaPasos(
            actual: 1,
            color: Colors.green,
            pasos: [
              (texto: 'Cotizado', cuando: 'Ayer', llave: null),
              (texto: 'Aprobado', cuando: 'Hoy', llave: null),
              (texto: 'Corte', cuando: 'Mañana', llave: null),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ayer'), findsOneWidget);
      expect(find.text('Hoy'), findsOneWidget);
      expect(find.text('Corte'), findsOneWidget);
      expect(find.text('Mañana'), findsNothing);
    });
  });

  group('Un solo botón principal', () {
    testWidgets('con varios pagos por revisar, solo el primero lo lleva', (tester) async {
      AvisoPago pago(String id) => AvisoPago(
        presupuestoId: id,
        clienteId: 'c$id',
        folio: 'VP-2026-00$id',
        montoCentavos: 100000,
        totalCentavos: 200000,
        metodo: MetodoPago.transferencia,
        entrega: Entrega.instalacion,
        estado: EstadoPago.avisado,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            pagosPorRevisarProvider.overrideWith((ref) => Stream.value([pago('41'), pago('42'), pago('43')])),
            presupuestosProvider.overrideWith((ref) => Stream.value(const <Presupuesto>[])),
          ],
          child: app(const PagosPorRevisar()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('3 pagos por revisar'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Revisar'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Revisar'), findsNWidgets(2));
    });
  });
}
