import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vidrio_presupuestos/core/calculos/calculadora_presupuesto.dart';
import 'package:vidrio_presupuestos/core/preferencias/preferencias.dart';
import 'package:vidrio_presupuestos/core/sesion/sesion.dart';
import 'package:vidrio_presupuestos/core/theme/app_theme.dart';
import 'package:vidrio_presupuestos/features/metas/data/metas_provider.dart';
import 'package:vidrio_presupuestos/core/theme/acentos.dart';
import 'package:vidrio_presupuestos/features/metas/domain/metas.dart';
import 'package:vidrio_presupuestos/features/metas/domain/premios.dart';
import 'package:vidrio_presupuestos/features/metas/presentation/premios_widgets.dart';
import 'package:vidrio_presupuestos/features/metas/presentation/metas_widgets.dart';
import 'package:vidrio_presupuestos/features/presupuestos/data/presupuestos_repositorio.dart';
import 'package:vidrio_presupuestos/features/presupuestos/domain/presupuesto.dart';

void main() {
  const pieza = ElementoPresupuesto(
    id: 'e1',
    nombre: 'Ventana',
    materialNombre: 'Claro',
    altoCm: 100,
    anchoCm: 100,
    cantidad: 1,
    precioM2Centavos: 100000,
  );

  Presupuesto p(String id, EstadoPresupuesto estado, DateTime fecha, {String cliente = 'c1', DateTime? aprobada}) =>
      Presupuesto(
        id: id,
        folio: 'VP-$id',
        fecha: fecha,
        estado: estado,
        cliente: {'id': cliente, 'nombre': 'Ana', 'telefono': '4181234567'},
        negocio: const {},
        tipoTrabajo: TipoTrabajo.ventanas,
        elementos: const [pieza],
        parametros: const ParametrosCalculo(),
        historial: [
          if (aprobada != null) CambioEstado(estado: EstadoPresupuesto.aceptado, fecha: aprobada, usuarioNombre: 'Ana'),
        ],
        creadoPor: 'u1',
        actualizadoEn: fecha,
      );

  final hoy = DateTime(2026, 12, 15, 12);

  group('Metas', () {
    test('lo vendido del mes cuenta por la fecha en que se aprobó', () {
      final lista = [
        p('a', EstadoPresupuesto.aceptado, DateTime(2026, 11, 28), aprobada: DateTime(2026, 12, 2)),
        p('b', EstadoPresupuesto.aceptado, DateTime(2026, 11, 5), aprobada: DateTime(2026, 11, 6)),
        p('c', EstadoPresupuesto.enviado, DateTime(2026, 12, 10)),
      ];
      final total = lista.first.totalCentavos;
      expect(Metas.vendidoMes(lista, hoy), total);
      final m = ProgresoMeta.calcular(lista, total * 2, hoy);
      expect(m.porcentaje, 50);
      expect(m.cumplida, isFalse);
      expect(m.diasRestantes, 17); // del 15 al 31 de diciembre
      expect(m.porDiaCentavos, (total / 17).ceil());
      expect(ProgresoMeta.calcular(lista, total, hoy).cumplida, isTrue);
      expect(ProgresoMeta.calcular(lista, 0, hoy).definida, isFalse);
    });

    test('racha de días seguidos (hoy o hasta ayer)', () {
      final lista = [
        p('1', EstadoPresupuesto.enviado, DateTime(2026, 12, 14, 9)),
        p('2', EstadoPresupuesto.enviado, DateTime(2026, 12, 13, 9)),
        p('3', EstadoPresupuesto.enviado, DateTime(2026, 12, 11, 9)),
        p('4', EstadoPresupuesto.borrador, DateTime(2026, 12, 15, 9)),
      ];
      // Hoy solo hay un borrador: la racha sigue viva desde ayer (14 y 13).
      expect(Metas.racha(lista, hoy), 2);
      expect(Metas.cotizacionesHoy(lista, hoy), 0);
      expect(Metas.racha(const [], hoy), 0);
    });

    test('nivel por experiencia', () {
      expect(Nivel.de(0).nombre, 'Aprendiz');
      expect(Nivel.de(100).numero, 2);
      expect(Nivel.de(450).nombre, 'Oficial vidriero');
      expect(Nivel.de(450).faltan, 550);
      expect(Nivel.de(9999).hasta, isNull);
      final lista = [
        p('a', EstadoPresupuesto.aceptado, hoy),
        p('b', EstadoPresupuesto.enviado, hoy),
        p('c', EstadoPresupuesto.borrador, hoy),
      ];
      expect(Nivel.experiencia(lista), 70);
    });

    test('logros y nivel del cliente', () {
      final lista = [p('a', EstadoPresupuesto.aceptado, hoy)];
      final logros = Logro.calcular(lista, ProgresoMeta.calcular(lista, 0, hoy), hoy);
      bool logrado(String id) => logros.firstWhere((l) => l.id == id).logrado;
      expect(logrado('primera'), isTrue);
      expect(logrado('venta'), isTrue);
      expect(logrado('diez'), isFalse);
      expect(logrado('meta'), isFalse);
      expect(NivelCliente.de(0).nombre, 'Bronce');
      expect(NivelCliente.de(350).nombre, 'Plata');
      expect(NivelCliente.de(350).faltan, 650);
      expect(NivelCliente.de(5000).siguiente, isNull);
    });
  });

  test('logros nuevos: cliente fiel, mes productivo, venta grande y rareza', () {
    final hoy = DateTime(2026, 12, 16);
    final lista = [
      for (var i = 0; i < 3; i++) p('f$i', EstadoPresupuesto.enviado, hoy),
      p('otro', EstadoPresupuesto.enviado, hoy, cliente: 'c2'),
      p('b', EstadoPresupuesto.borrador, hoy, cliente: 'c3'),
    ];
    final logros = Logro.calcular(lista, ProgresoMeta.calcular(lista, 0, hoy), hoy);
    Logro de(String id) => logros.firstWhere((l) => l.id == id);
    expect(de('fieles').logrado, isTrue);
    expect(de('mes20').actual, 4);
    expect(de('ticket').logrado, isFalse);
    expect(de('cien').objetivo, 100);
    expect(de('primera').rareza, Rareza.comun);
    expect(de('ticket').rareza, Rareza.raro);
    expect(de('cien').rareza, Rareza.legendario);
    // Cada logro nuevo tiene su premio y los ids no se repiten.
    final ids = Premios.catalogo.map((x) => x.id).toList();
    expect(ids.toSet().length, ids.length);
    for (final l in ['fieles', 'ticket', 'mes20', 'cierres25', 'racha30', 'cien']) {
      expect(Premios.catalogo.where((x) => x.logroId == l), hasLength(1), reason: l);
    }
    expect(Premios.coloresDisponibles({'color_rubi', 'color_aurora'}), [...Acento.gratis, Acento.aurora, Acento.rubi]);
    expect(Premios.premioDeColor(Acento.menta), isNull);
    expect(Premios.premioDeColor(Acento.rubi)!.logroId, 'cien');
    expect(Premios.accesoriosDisponibles({'vidrin_medalla'}), [AccesorioVidrin.ninguno, AccesorioVidrin.medalla]);
  });

  testWidgets('se pone la meta y la pantalla muestra logros', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final ahora = DateTime.now();
    final lista = [p('a', EstadoPresupuesto.aceptado, ahora, aprobada: ahora)];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          preferenciasProvider.overrideWithValue(prefs),
          sesionActualProvider.overrideWithValue(
            const Sesion(estado: EstadoSesion.activa, uid: 'u1', negocioId: 'n1', rol: Rol.administrador),
          ),
          presupuestosProvider.overrideWith((ref) => Stream.value(lista)),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(body: SingleChildScrollView(child: MetaTarjeta())),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Poner meta'), findsOneWidget);
    await tester.tap(find.byKey(const Key('meta_poner')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('meta_monto')), '5000');
    await tester.tap(find.byKey(const Key('meta_guardar')));
    await tester.pumpAndSettle();
    expect(prefs.getInt('meta_mensual_n1'), 500000);
    expect(find.textContaining('de \$'), findsWidgets);
    expect(find.textContaining('Nivel 1'), findsOneWidget);
  });

  group('Premios', () {
    Logro l(String id, bool hecho) => Logro(id, id, 'Haz $id', hecho ? 1 : 0, 1);
    final ahora = DateTime(2026, 12, 16);

    test('se ganan con los logros y el trofeo con la meta del mes', () {
      final logros = [l('primera', true), l('diez', false), l('meta', true)];
      final abrir = Premios.porAbrir(logros, {}, ahora).map((p) => p.id).toList();
      expect(abrir, ['color_esmeralda', 'vidrin_corona', 'trofeo_2026-12']);
      expect(Premios.siguiente(logros, {})!.premio.id, 'vidrin_casco');
      // Abiertos ya no se vuelven a ofrecer y quedan para siempre.
      final abiertos = {'color_esmeralda', 'trofeo_2026-12'};
      expect(Premios.porAbrir(logros, abiertos, ahora).map((p) => p.id), ['vidrin_corona']);
      expect(Premios.estado(Premios.catalogo.first, [l('primera', false)], abiertos), EstadoPremio.abierto);
      expect(Premios.coloresDisponibles(abiertos), [...Acento.gratis, Acento.esmeralda]);
      expect(Premios.trofeos(abiertos), ['trofeo_2026-12']);
      expect(Premios.nombreTrofeo('trofeo_2026-12'), 'diciembre 2026');
    });
  });

  testWidgets('el cofre se abre, guarda el premio y lo usa', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final ahora = DateTime.now();
    final lista = [p('a', EstadoPresupuesto.aceptado, ahora, aprobada: ahora)];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          preferenciasProvider.overrideWithValue(prefs),
          sesionActualProvider.overrideWithValue(
            const Sesion(estado: EstadoSesion.activa, uid: 'u1', negocioId: 'n1', rol: Rol.administrador),
          ),
          presupuestosProvider.overrideWith((ref) => Stream.value(lista)),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(body: SingleChildScrollView(child: PremioPendienteTarjeta())),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('¡Ganaste un premio!'), findsOneWidget);
    await tester.tap(find.byKey(const Key('premio_abrir')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cofre_abrir')));
    await tester.pumpAndSettle();
    expect(find.text('Color Esmeralda'), findsOneWidget);
    expect(prefs.getStringList('premios_abiertos_n1'), contains('color_esmeralda'));
    await tester.tap(find.byKey(const Key('premio_usar')));
    await tester.pumpAndSettle();
    expect(prefs.getString(AcentoNotifier.clave), 'esmeralda');
  });
}
