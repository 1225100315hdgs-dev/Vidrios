import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vidrio_presupuestos/core/calculos/calculadora_presupuesto.dart';
import 'package:vidrio_presupuestos/core/theme/app_palette.dart';
import 'package:vidrio_presupuestos/core/theme/app_theme.dart';
import 'package:vidrio_presupuestos/core/utilidades/fechas.dart';
import 'package:vidrio_presupuestos/core/widgets/azulejos.dart';
import 'package:vidrio_presupuestos/core/widgets/cerro.dart';
import 'package:vidrio_presupuestos/core/widgets/comunes.dart';
import 'package:vidrio_presupuestos/core/widgets/fachada.dart';
import 'package:vidrio_presupuestos/core/widgets/portada.dart';
import 'package:vidrio_presupuestos/features/presupuestos/domain/presupuesto.dart';
import 'package:vidrio_presupuestos/features/presupuestos/presentation/casa_cotizacion.dart';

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

void main() {
  group('Pinturas', () {
    test('cada nombre e ícono tiene siempre la misma pintura', () {
      expect(Pintura.para('Rosa Díaz'), Pintura.para('  rosa díaz '));
      expect(Pintura.calle, contains(Pintura.para(Icons.handyman_rounded)));
      expect(Pintura.para(Icons.handyman_rounded), Pintura.para(Icons.handyman_rounded));
    });

    test('folios seguidos quedan de colores distintos', () {
      for (var i = 40; i < 60; i++) {
        final a = CasaCotizacion.deFolio(cotizacion(folio: 'VP-2026-00$i'));
        final b = CasaCotizacion.deFolio(cotizacion(folio: 'VP-2026-00${i + 1}'));
        expect(a, isNot(b));
      }
      // Sin conexión el folio es temporal y puede no traer número.
      expect(Pintura.calle, contains(CasaCotizacion.deFolio(cotizacion(folio: 'TMP-ABCDEF'))));
    });
  });

  group('Ventanas a escala', () {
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

    test('caben en la pared, no se enciman y todas usan la misma escala', () {
      const area = Size(300, 160);
      const vanos = [Vano(150, 120), Vano(150, 120), Vano(90, 60), Vano(60, 210), Vano(300, 220)];
      for (var n = 1; n <= vanos.length; n++) {
        final lista = vanos.take(n).toList();
        final r = acomodarVanos(lista, area);
        expect(r, hasLength(n));
        dentroYSinEncimarse(r, area);
        final escala = r.first.width / lista.first.ancho;
        for (var i = 0; i < n; i++) {
          expect(r[i].width / lista[i].ancho, closeTo(escala, 1e-9));
          expect(r[i].height / lista[i].alto, closeTo(escala, 1e-9));
        }
      }
    });

    test('la última fila se apoya en el guardapolvo', () {
      final r = acomodarVanos(const [Vano(100, 100), Vano(80, 40)], const Size(200, 90));
      expect(r.map((x) => x.bottom).reduce((a, b) => a > b ? a : b), closeTo(90, 1e-9));
    });

    test('sin piezas o sin espacio no dibuja nada', () {
      expect(acomodarVanos(const [], const Size(100, 100)), isEmpty);
      expect(acomodarVanos(const [Vano(1, 1)], Size.zero), isEmpty);
    });
  });

  group('La cotización como casa', () {
    test('cada estado tiene su luz y solo la aprobada está encendida', () {
      expect(CasaCotizacion.luz(EstadoPresupuesto.borrador), LuzVentana.trazo);
      expect(CasaCotizacion.luz(EstadoPresupuesto.pendiente), LuzVentana.apagada);
      expect(CasaCotizacion.luz(EstadoPresupuesto.enviado), LuzVentana.media);
      expect(CasaCotizacion.luz(EstadoPresupuesto.aceptado), LuzVentana.encendida);
      for (final e in [EstadoPresupuesto.rechazado, EstadoPresupuesto.vencido, EstadoPresupuesto.cancelado]) {
        expect(CasaCotizacion.luz(e), LuzVentana.cerrada);
      }
    });

    test('las piezas se dibujan con su medida, su cantidad y su tipo', () {
      const elementos = [
        ElementoPresupuesto(id: 'a', nombre: 'Ventana', anchoCm: 150, altoCm: 120, cantidad: 2, precioM2Centavos: 0),
        ElementoPresupuesto(
          id: 'b',
          nombre: 'Espejo de baño',
          anchoCm: 90,
          altoCm: 60,
          cantidad: 1,
          precioM2Centavos: 0,
        ),
        ElementoPresupuesto(id: 'c', nombre: 'Sin medida', anchoCm: 0, altoCm: 60, cantidad: 1, precioM2Centavos: 0),
      ];
      final v = CasaCotizacion.vanos(elementos, TipoTrabajo.ventanas);
      expect(v, hasLength(3));
      expect(v[0].ancho, 150);
      expect(v[0].hojas, 2);
      expect(v[2].tipo, TipoVano.espejo);
      expect(CasaCotizacion.vano(90, 210, TipoTrabajo.puertas).tipo, TipoVano.puerta);
      expect(CasaCotizacion.vanos(elementos, TipoTrabajo.ventanas, maximo: 1), hasLength(1));
    });

    testWidgets('la calle muestra cliente, importe, estado y folio, con letra normal y grande', (tester) async {
      for (final escala in [1.0, 1.6]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MediaQuery(
              data: MediaQueryData(size: const Size(390, 844), textScaler: TextScaler.linear(escala)),
              child: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 390,
                    child: CasaEnCalle(cotizacion(cliente: 'Constructora Ramírez'), onTap: () {}, ultima: true),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Constructora Ramírez'), findsOneWidget);
        expect(find.text('Enviada'), findsOneWidget);
        expect(find.text('VP-2026-0042'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });
  });

  test('fechas cercanas en palabras', () {
    final hoy = DateTime(2027, 2, 18, 9);
    expect(Fechas.cercana(DateTime(2027, 2, 18, 23), hoy).toLowerCase(), 'hoy');
    expect(Fechas.cercana(DateTime(2027, 2, 17, 1), hoy).toLowerCase(), 'ayer');
    expect(Fechas.cercana(DateTime(2027, 2, 3), hoy), contains('3'));
  });

  test('el sol sale por la izquierda y se mete por la derecha; la luna igual', () {
    expect(Astro.posicion(DateTime(2027, 2, 18, 6)), 0);
    expect(Astro.posicion(DateTime(2027, 2, 18, 12, 30)), closeTo(0.5, 0.01));
    expect(Astro.posicion(DateTime(2027, 2, 18, 19)), 0);
    expect(Astro.posicion(DateTime(2027, 2, 19, 5, 59)), greaterThan(0.95));
  });

  group('Portada', () {
    test('una cifra en cero deja su ventana apagada', () {
      expect(const DatoPortada('12', 'Activos').encendido, isTrue);
      expect(const DatoPortada(r'$1,200.00', 'Vendido').encendido, isTrue);
      expect(const DatoPortada('0', 'Nuevos').encendido, isFalse);
      expect(const DatoPortada(r'$0.00', 'Vendido').encendido, isFalse);
      expect(const DatoPortada('—', 'Folio').encendido, isFalse);
    });

    testWidgets('muestra título y cifras, y los azulejos responden al toque', (tester) async {
      var tocado = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: ListView(
              children: [
                const Seccion(titulo: 'Datos', child: Text('Ana')),
                const Portada(
                  icono: Icons.people_rounded,
                  titulo: 'Clientes',
                  subtitulo: 'Tu cartera',
                  datos: [DatoPortada('12', 'Activos'), DatoPortada('3', 'Nuevos')],
                ),
                PanelAzulejos(
                  columnas: 2,
                  hijos: [
                    Azulejo(
                      key: const Key('azulejo'),
                      icono: Icons.handyman_rounded,
                      texto: 'Herramientas',
                      pintura: Pintura.anil,
                      onTap: () => tocado = true,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Clientes'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('Nuevos'), findsOneWidget);
      expect(find.byKey(const Key('portada_guardapolvo')), findsOneWidget);
      // Los títulos van como se escriben, sin mayúsculas forzadas.
      expect(find.text('Datos'), findsOneWidget);
      await tester.tap(find.byKey(const Key('azulejo')));
      expect(tocado, isTrue);
    });
  });
}
