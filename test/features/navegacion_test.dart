import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vidrio_presupuestos/app.dart';
import 'package:vidrio_presupuestos/core/firebase/rutas_firestore.dart';
import 'package:vidrio_presupuestos/core/preferencias/preferencias.dart';
import 'package:vidrio_presupuestos/core/sesion/sesion.dart';
import 'package:vidrio_presupuestos/core/theme/theme_mode_provider.dart';

/// Pruebas de navegación sin Firebase real: se reemplazan el arranque, la
/// sesión y Firestore (FakeFirebaseFirestore).
void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Widget app({required Sesion sesion}) => ProviderScope(
        retry: (intento, error) => null,
        overrides: [
          arranqueProvider
              .overrideWith((ref) async => Arranque(preferencias: prefs)),
          sesionProvider.overrideWith((ref) => Stream.value(sesion)),
          firestoreProvider.overrideWithValue(FakeFirebaseFirestore()),
        ],
        child: const VidrioApp(),
      );

  const empleado = Sesion(
    estado: EstadoSesion.activa,
    uid: 'u1',
    correo: 'empleado@vidrio.mx',
    nombre: 'Ana López',
    negocioId: 'n1',
    rol: Rol.empleado,
  );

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
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('con sesión activa se llega a Inicio con 4 pestañas',
      (tester) async {
    await tester.pumpWidget(app(sesion: empleado));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(4));
    expect(find.text('Hola, Ana'), findsOneWidget);
  });

  testWidgets('las 4 secciones cambian de pantalla', (tester) async {
    await tester.pumpWidget(app(sesion: empleado));
    await tester.pumpAndSettle();
    for (final s in ['Inicio', 'Catálogo', 'Cotizaciones', 'Ajustes']) {
      expect(find.widgetWithText(NavigationDestination, s), findsOneWidget);
    }

    await tester.tap(find.widgetWithText(NavigationDestination, 'Catálogo'));
    await tester.pumpAndSettle();
    expect(find.text('Tu catálogo está listo para llenarse'), findsOneWidget);

    await tester.tap(find.widgetWithText(NavigationDestination, 'Cotizaciones'));
    await tester.pumpAndSettle();
    expect(find.text('Aún no tienes presupuestos. ¡Crea el primero!'),
        findsOneWidget);

    // Clientes vive en la pestaña superior de Cotizaciones.
    await tester.tap(find.widgetWithText(Tab, 'Clientes'));
    await tester.pumpAndSettle();
    expect(find.text('Aún no tienes clientes'), findsOneWidget);
  });

  testWidgets('el modo oscuro se aplica y se guarda en el teléfono',
      (tester) async {
    await tester.pumpWidget(app(sesion: empleado));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(NavigationDestination, 'Ajustes'));
    await tester.pumpAndSettle();
    expect(find.textContaining('empleado@vidrio.mx'), findsOneWidget);
    // El empleado no ve las opciones de administración.
    expect(find.text('Usuarios'), findsNothing);
    expect(find.text('Negocio'), findsNothing);

    await tester.tap(find.text('Oscuro'));
    await tester.pumpAndSettle();

    final contexto = tester.element(find.byKey(const Key('selector_tema')));
    expect(Theme.of(contexto).brightness, Brightness.dark);
    expect(prefs.getString(ThemeModeNotifier.clave), 'dark');
  });

  testWidgets('Nueva cotización abre todo en una sola pantalla', (tester) async {
    await tester.pumpWidget(app(sesion: admin));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('inicio_nueva_cotizacion')));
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

  testWidgets('el botón sol/luna alterna el tema', (tester) async {
    await tester.pumpWidget(app(sesion: empleado));
    await tester.pumpAndSettle();
    final antes = Theme.of(tester.element(find.byKey(const Key('boton_tema')).first))
        .brightness;
    await tester.tap(find.byKey(const Key('boton_tema')).first);
    await tester.pumpAndSettle();
    final despues = Theme.of(tester.element(find.byKey(const Key('boton_tema')).first))
        .brightness;
    expect(despues, isNot(antes));
  });

  testWidgets('si falta Firebase, el Splash muestra el error y Reintentar',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
      retry: (intento, error) => null,
      overrides: [
        arranqueProvider.overrideWith((ref) async => throw UnsupportedError(
            'Ejecuta "flutterfire configure" en la carpeta del proyecto.')),
      ],
      child: const VidrioApp(),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('splash_error')), findsOneWidget);
    expect(find.textContaining('Falta la configuración de Firebase'),
        findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });
}
