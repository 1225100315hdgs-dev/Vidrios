import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';
import 'package:vidrio_presupuestos/app.dart';
import 'package:vidrio_presupuestos/core/router/rutas.dart';
import 'package:vidrio_presupuestos/core/widgets/barra_inferior.dart';
import 'package:vidrio_presupuestos/core/firebase/rutas_firestore.dart';
import 'package:vidrio_presupuestos/core/preferencias/preferencias.dart';
import 'package:vidrio_presupuestos/core/sesion/sesion.dart';
import 'package:vidrio_presupuestos/core/theme/theme_mode_provider.dart';
import 'package:vidrio_presupuestos/core/utilidades/dinero.dart';
import 'package:vidrio_presupuestos/core/calculos/calculadora_presupuesto.dart';
import 'package:vidrio_presupuestos/features/cobros/presentation/cobros_pantalla.dart';
import 'package:vidrio_presupuestos/features/presupuestos/domain/presupuesto.dart';

/// Pruebas de navegación sin Firebase real: se reemplazan el arranque, la
/// sesión y Firestore (FakeFirebaseFirestore).
void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Widget app({required Sesion sesion, FakeFirebaseFirestore? db}) => ProviderScope(
    retry: (intento, error) => null,
    overrides: [
      arranqueProvider.overrideWith((ref) async => Arranque(preferencias: prefs)),
      sesionProvider.overrideWith((ref) => Stream.value(sesion)),
      firestoreProvider.overrideWithValue(db ?? FakeFirebaseFirestore()),
    ],
    child: const VidrioApp(),
  );

  const ana = Sesion(
    estado: EstadoSesion.activa,
    uid: 'u1',
    correo: 'ana@vidrio.mx',
    nombre: 'Ana López',
    negocioId: 'n1',
    rol: Rol.administrador,
  );

  const cliente = Sesion(
    estado: EstadoSesion.activa,
    uid: 'u3',
    correo: 'rosa@correo.mx',
    nombre: 'Rosa Díaz',
    negocioId: 'n1',
    rol: Rol.cliente,
    clienteId: 'c1',
  );

  Presupuesto cotizacion(String id, EstadoPresupuesto estado, {String clienteId = 'c1'}) => Presupuesto(
    id: id,
    folio: 'VP-$id',
    fecha: DateTime.now().subtract(const Duration(days: 1)),
    estado: estado,
    cliente: {'id': clienteId, 'nombre': 'Rosa Díaz', 'telefono': '4181234567'},
    negocio: const {'nombre': 'Vidrios Cristal'},
    tipoTrabajo: TipoTrabajo.ventanas,
    elementos: const [
      ElementoPresupuesto(
        id: 'e1',
        nombre: 'Ventana',
        materialNombre: 'Claro',
        altoCm: 100,
        anchoCm: 120,
        cantidad: 1,
        precioM2Centavos: 60000,
      ),
    ],
    parametros: const ParametrosCalculo(),
    creadoPor: 'u2',
    actualizadoEn: DateTime.now(),
  );

  Future<FakeFirebaseFirestore> conCotizaciones() async {
    final db = FakeFirebaseFirestore();
    for (final p in [
      cotizacion('1', EstadoPresupuesto.enviado),
      cotizacion('2', EstadoPresupuesto.borrador),
      cotizacion('3', EstadoPresupuesto.aceptado),
    ]) {
      await db.doc('negocios/n1/presupuestos/${p.id}').set(p.aMapa());
    }
    return db;
  }

  const admin = Sesion(
    estado: EstadoSesion.activa,
    uid: 'u2',
    correo: 'dueno@vidrio.mx',
    nombre: 'Luis Pérez',
    negocioId: 'n1',
    rol: Rol.administrador,
  );

  testWidgets('sin sesión se llega al login', (tester) async {
    await tester.pumpWidget(app(sesion: Sesion.sinSesion));
    await tester.pumpAndSettle();
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Tengo un código de invitación'), findsOneWidget);
    expect(find.byType(BarraInferior), findsNothing);
  });

  testWidgets('con sesión activa se llega a Inicio con 4 pestañas', (tester) async {
    await tester.pumpWidget(app(sesion: ana));
    await tester.pumpAndSettle();
    expect(find.byType(BarraInferior), findsOneWidget);
    for (final s in ['Inicio', 'Catálogo', 'Cotizaciones', 'Ajustes']) {
      expect(find.byKey(Key('nav_$s')), findsOneWidget);
    }
    expect(find.text('Hola, Ana'), findsOneWidget);
  });

  testWidgets('las 4 secciones cambian de pantalla', (tester) async {
    await tester.pumpWidget(app(sesion: ana));
    await tester.pumpAndSettle();
    for (final s in ['Inicio', 'Catálogo', 'Cotizaciones', 'Ajustes']) {
      expect(find.byKey(Key('nav_$s')), findsOneWidget);
    }

    await tester.tap(find.byKey(const Key('nav_Catálogo')));
    await tester.pumpAndSettle();
    expect(find.text('Tu catálogo está listo para llenarse'), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav_Cotizaciones')));
    await tester.pumpAndSettle();
    expect(find.text('Aún no tienes presupuestos. ¡Crea el primero!'), findsOneWidget);

    // Clientes vive arriba, junto a Cotizaciones.
    await tester.tap(find.text('Clientes'));
    await tester.pumpAndSettle();
    expect(find.text('Aún no tienes clientes'), findsOneWidget);
  });

  testWidgets('atrás desde otra pestaña regresa directo a Inicio, sin preguntar', (tester) async {
    await tester.pumpWidget(app(sesion: ana));
    await tester.pumpAndSettle();

    for (final s in ['Cotizaciones', 'Catálogo', 'Ajustes']) {
      await tester.tap(find.byKey(Key('nav_$s')));
      await tester.pumpAndSettle();
      expect(find.text('Hola, Ana'), findsNothing);

      // Botón «atrás» del teléfono.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Hola, Ana'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
    }
  });

  testWidgets('el modo oscuro se aplica y se guarda en el teléfono', (tester) async {
    await tester.pumpWidget(app(sesion: ana));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('nav_Ajustes')));
    await tester.pumpAndSettle();
    expect(find.textContaining('ana@vidrio.mx'), findsOneWidget);

    // De fábrica abre en claro, como la sala de una vidriería.
    Brightness brillo() => Theme.of(tester.element(find.byKey(const Key('selector_tema')))).brightness;
    expect(brillo(), Brightness.light);

    // Se sube la sección para que el saludo de Vidrín no la tape.
    await tester.ensureVisible(find.byKey(const Key('selector_tema')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('modo_dark')));
    await tester.pumpAndSettle();
    expect(brillo(), Brightness.dark);
    expect(prefs.getString(ThemeModeNotifier.clave), 'dark');

    await tester.tap(find.byKey(const Key('modo_light')));
    await tester.pumpAndSettle();
    expect(brillo(), Brightness.light);
    expect(prefs.getString(ThemeModeNotifier.clave), 'light');
  });

  testWidgets('Nueva cotización abre todo en una sola pantalla', (tester) async {
    await tester.pumpWidget(app(sesion: admin));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('barra_accion_central')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('flujo_cliente_nombre')), findsOneWidget);
    expect(find.byKey(const Key('rapida_ancho')), findsOneWidget);
    expect(find.byKey(const Key('rapida_alto')), findsOneWidget);
    expect(find.byKey(const Key('flujo_revisar')), findsOneWidget);
    // La hoja de medidas del cliente se puede fotografiar (está arriba).
    expect(find.byKey(const Key('flujo_fotos_hoja')), findsOneWidget);
    // Sin catálogo se cotiza con precio escrito a mano.
    expect(find.byKey(const Key('rapida_precio')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('rapida_tipo')), 'Claro 6 mm');
    await tester.enterText(find.byKey(const Key('rapida_precio')), '1000');
    await tester.enterText(find.byKey(const Key('rapida_ancho')), '92');
    await tester.enterText(find.byKey(const Key('rapida_alto')), '57');
    await tester.pump();
    // Se ve cómo se cobra antes de agregar la pieza.
    expect(find.byKey(const Key('rapida_explicacion')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('rapida_agregar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('rapida_agregar')));
    await tester.pumpAndSettle();
    expect(find.text('Pieza 1'), findsOneWidget);

    // Varias medidas a la vez: dos filas y un solo "Agregar".
    await tester.enterText(find.byKey(const Key('rapida_ancho')), '60');
    await tester.enterText(find.byKey(const Key('rapida_alto')), '40');
    await tester.ensureVisible(find.byKey(const Key('rapida_otra_medida')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('rapida_otra_medida')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('rapida_ancho_1')), '80');
    await tester.enterText(find.byKey(const Key('rapida_alto_1')), '50');
    await tester.pump();
    expect(find.text('Agregar 2 medidas'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('rapida_agregar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('rapida_agregar')));
    await tester.pumpAndSettle();
    // Se agregaron las dos medidas de un jalón (la lista puede no tener ya
    // en pantalla la tercera pieza, por eso se revisa el aviso).
    expect(find.text('2 piezas agregadas'), findsOneWidget);
    expect(find.text('Pieza 2', skipOffstage: false), findsOneWidget);
  });

  testWidgets('lo agregado se ve, se edita y se quita (con deshacer)', (tester) async {
    await tester.pumpWidget(app(sesion: admin));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('barra_accion_central')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('rapida_tipo')), 'Claro 6 mm');
    await tester.enterText(find.byKey(const Key('rapida_precio')), '1000');
    await tester.enterText(find.byKey(const Key('rapida_ancho')), '92');
    await tester.enterText(find.byKey(const Key('rapida_alto')), '57');
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('rapida_agregar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('rapida_agregar')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('flujo_lo_agregado')), findsOneWidget);
    expect(find.text('92.0 × 57.0 cm, 1 pza'), findsOneWidget);

    // Editar: cambia medidas y piezas desde la hoja rápida.
    await tester.ensureVisible(find.byKey(const Key('pieza_editar_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pieza_editar_1')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('rapida_editar_ancho')), '100');
    await tester.enterText(find.byKey(const Key('rapida_editar_piezas')), '2');
    await tester.pump();
    await tester.tap(find.byKey(const Key('rapida_editar_guardar')));
    await tester.pumpAndSettle();
    expect(find.text('100.0 × 57.0 cm, 2 pza'), findsOneWidget);

    // Quitar y deshacer.
    await tester.ensureVisible(find.byKey(const Key('pieza_quitar_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pieza_quitar_1')));
    await tester.pumpAndSettle();
    expect(find.text('100.0 × 57.0 cm, 2 pza'), findsNothing);
    expect(find.byKey(const Key('flujo_lo_agregado')), findsNothing);
    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect(find.text('100.0 × 57.0 cm, 2 pza'), findsOneWidget);
  });

  testWidgets('el cliente entra a SU app: ve sus cotizaciones y no el menú de la vidriería', (tester) async {
    await tester.pumpWidget(app(sesion: cliente, db: await conCotizaciones()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('cliente_inicio')), findsOneWidget);
    expect(find.text('Hola, Rosa'), findsOneWidget);
    expect(find.text('Tienes 1 cotización esperando tu respuesta.'), findsOneWidget);
    // El borrador no se le muestra; la enviada va primero.
    expect(find.textContaining('VP-1'), findsOneWidget);
    expect(find.textContaining('VP-3'), findsOneWidget);
    expect(find.textContaining('VP-2'), findsNothing);
    expect(find.byKey(const Key('nav_Ajustes')), findsNothing);
    expect(find.byKey(const Key('nav_Mis trabajos')), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav_Mis trabajos')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('seguimiento_trabajo')), findsOneWidget);
    expect(find.text('Avance de tu trabajo'), findsOneWidget);
    expect(find.byKey(const Key('seguimiento_avanzar')), findsNothing);

    await tester.tap(find.byKey(const Key('nav_Puntos')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('cliente_saldo_puntos')), findsOneWidget);
  });

  testWidgets('el cliente acepta su cotización (sin escribir en la bitácora)', (tester) async {
    final db = await conCotizaciones();
    await tester.pumpWidget(app(sesion: cliente, db: db));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cliente_cotizacion_0')));
    await tester.pumpAndSettle();
    expect(find.text('VP-1'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('cliente_aceptar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cliente_aceptar')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aceptar').last);
    await tester.pumpAndSettle();
    // Ofrece firmar; esta vez no.
    expect(find.text('¡Gracias!'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    final doc = await db.doc('negocios/n1/presupuestos/1').get();
    expect(doc.data()!['estado'], 'aceptado');
    expect((await db.collection('negocios/n1/bitacora').get()).docs, isEmpty);
    expect(find.byKey(const Key('cliente_aceptar')), findsNothing);
    expect(find.byKey(const Key('cliente_firmar'), skipOffstage: false), findsOneWidget);
  });

  testWidgets('el cliente ve el catálogo con precio público y sin costos', (tester) async {
    final db = await conCotizaciones();
    await db.doc('negocios/n1/materiales/m1').set({
      'nombre': 'Claro',
      'categoria': 'Vidrio',
      'tipoVidrio': 'Claro',
      'grosorMm': 6,
      'precioCentavos': 60000,
      'unidad': 'm2',
      'activo': true,
    });
    await tester.pumpWidget(app(sesion: cliente, db: db));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav_Catálogo')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('cliente_catalogo')), findsOneWidget);
    expect(find.text('Claro 6 mm'), findsOneWidget);
    // 600 + IVA 16 % = 696 (configuración por omisión).
    expect(find.textContaining(Dinero.formatear(69600), findRichText: true), findsOneWidget);
  });

  testWidgets('el cliente avisa su pago y elige pasar a recoger', (tester) async {
    final db = await conCotizaciones();
    await db.doc('negocios/n1/configuracion/cobro').set({
      'ligaPago': '',
      'banco': 'BBVA',
      'titular': 'Vidrios Cristal',
      'clabe': '012345678901234567',
      'porcentajeAnticipo': 50,
    });
    await tester.pumpWidget(app(sesion: cliente, db: db));
    await tester.pumpAndSettle();
    // VP-3 ya está aceptada (es la segunda en la lista).
    await tester.ensureVisible(find.byKey(const Key('cliente_cotizacion_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cliente_cotizacion_1')));
    await tester.pumpAndSettle();
    // El folio va en el título y también como concepto de la transferencia.
    expect(find.text('VP-3'), findsWidgets);
    expect(find.textContaining('012345678901234567'), findsOneWidget);
    // A media pantalla: arriba queda debajo de la barra del folio.
    Scrollable.ensureVisible(tester.element(find.byKey(const Key('pago_ya_pague'))), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pago_ya_pague')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya pagué').last);
    await tester.pumpAndSettle();
    final pago = await db.doc('negocios/n1/pagos/3').get();
    expect(pago.data()!['estado'], 'avisado');
    expect(pago.data()!['metodo'], 'transferencia');
    expect(pago.data()!['entrega'], 'recoger');
    expect(pago.data()!['clienteId'], 'c1');
    expect(find.textContaining('La vidriería lo está revisando'), findsOneWidget);
  });

  testWidgets('Cobros muestra lo cobrado del mes y guarda el anticipo', (tester) async {
    final db = FakeFirebaseFirestore();
    Map<String, Object> pago(int monto, String estado, String metodo) => {
      'clienteId': 'c1',
      'folio': 'VP-7',
      'montoCentavos': monto,
      'totalCentavos': 300000,
      'metodo': metodo,
      'entrega': 'recoger',
      'estado': estado,
      'referencia': '',
      'nota': '',
      'avisadoEn': DateTime.now(),
      'revisadoEn': DateTime.now(),
    };
    await db.doc('negocios/n1/pagos/7').set(pago(150000, 'confirmado', 'transferencia'));
    await db.doc('negocios/n1/pagos/8').set(pago(50000, 'avisado', 'liga'));
    await tester.pumpWidget(app(sesion: ana, db: db));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(BarraInferior))).push(Rutas.cobros);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('cobros_resumen')), findsOneWidget);
    // Cobrado del mes y lo que falta del mismo pago (1,500 de 3,000).
    expect(find.text(Dinero.formatear(150000)), findsNWidgets(2));
    expect(find.text('1 pago por revisar'), findsOneWidget);
    final lista = find.descendant(of: find.byType(CobrosPantalla), matching: find.byType(Scrollable)).first;
    // El anticipo queda debajo del resumen: se baja hasta verlo.
    await tester.ensureVisible(find.byKey(const Key('anticipo_30')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('anticipo_30')));
    await tester.pump();
    expect(tester.widget<Text>(find.byKey(const Key('cobro_porcentaje'))).data, '30');
    await tester.scrollUntilVisible(find.byKey(const Key('cobro_clabe')), 300, scrollable: lista);
    await tester.ensureVisible(find.byKey(const Key('cobro_clabe')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('cobro_clabe')), '012180001234567891');
    await tester.pump();
    expect(find.text('012 180 00123456789 1'), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const Key('cobro_guardar')), 300, scrollable: lista);
    await tester.ensureVisible(find.byKey(const Key('cobro_guardar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cobro_guardar')));
    await tester.pumpAndSettle();
    final d = await db.doc('negocios/n1/configuracion/cobro').get();
    expect(d.data()!['porcentajeAnticipo'], 30);
    expect(d.data()!['clabe'], '012180001234567891');
  });

  testWidgets('el cliente rechaza con motivo', (tester) async {
    final db = await conCotizaciones();
    await tester.pumpWidget(app(sesion: cliente, db: db));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cliente_cotizacion_0')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('cliente_rechazar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cliente_rechazar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('motivo_precio')));
    await tester.pumpAndSettle();
    final doc = await db.doc('negocios/n1/presupuestos/1').get();
    expect(doc.data()!['estado'], 'rechazado');
    expect(doc.data()!['motivoRechazo'], 'precio');
  });

  testWidgets('otra cotización igual: mismo cliente y piezas, sin guardar nada', (tester) async {
    final db = await conCotizaciones();
    await tester.pumpWidget(app(sesion: ana, db: db));
    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.byType(BarraInferior)));
    router.push(Rutas.presupuestoCopia('1'));
    await tester.pumpAndSettle();
    expect(find.text('Copia de VP-1'), findsOneWidget);
    expect(find.textContaining('Rosa Díaz'), findsWidgets);
    expect(find.textContaining('Ventana', skipOffstage: false), findsWidgets);
    // Nada se guarda hasta que se toca Guardar.
    expect((await db.collection('negocios/n1/presupuestos').get()).docs.length, 3);
  });

  testWidgets('el botón sol/luna alterna el tema', (tester) async {
    await tester.pumpWidget(app(sesion: ana));
    await tester.pumpAndSettle();
    final antes = Theme.of(tester.element(find.byKey(const Key('boton_tema')).first)).brightness;
    await tester.tap(find.byKey(const Key('boton_tema')).first);
    await tester.pumpAndSettle();
    final despues = Theme.of(tester.element(find.byKey(const Key('boton_tema')).first)).brightness;
    expect(despues, isNot(antes));
  });

  testWidgets('si falta Firebase, el Splash muestra el error y Reintentar', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (intento, error) => null,
        overrides: [
          arranqueProvider.overrideWith(
            (ref) async => throw UnsupportedError('Ejecuta "flutterfire configure" en la carpeta del proyecto.'),
          ),
        ],
        child: const VidrioApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('splash_error')), findsOneWidget);
    expect(find.textContaining('Falta la configuración de Firebase'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });
}
