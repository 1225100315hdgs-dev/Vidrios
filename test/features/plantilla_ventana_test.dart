import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vidrio_presupuestos/core/calculos/calculadora_presupuesto.dart';
import 'package:vidrio_presupuestos/core/preferencias/preferencias.dart';
import 'package:vidrio_presupuestos/core/theme/app_theme.dart';
import 'package:vidrio_presupuestos/features/catalogo/data/catalogo_repositorio.dart';
import 'package:vidrio_presupuestos/features/catalogo/domain/catalogo.dart';
import 'package:vidrio_presupuestos/features/plantillas/domain/plantilla.dart';
import 'package:vidrio_presupuestos/features/plantillas/presentation/plantilla_pantalla.dart';
import 'package:vidrio_presupuestos/features/presupuestos/domain/presupuesto.dart';

void main() {
  testWidgets('cotizar ventana corrediza: hojas con un toque, iguales y holguras recordadas', (tester) async {
    // Pantalla alta, como un teléfono, para que todo quepa sin trucos de scroll.
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'plantilla_ventana_corrediza_traslape': 6.0});
    final prefs = await SharedPreferences.getInstance();
    List<ElementoPresupuesto>? resultado;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          preferenciasProvider.overrideWithValue(prefs),
          materialesActivosProvider.overrideWith((ref) => Stream.value(const <MaterialCatalogo>[])),
          accesoriosActivosProvider.overrideWith((ref) => Stream.value(const <Accesorio>[])),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async {
                    resultado = await Navigator.of(context).push<List<ElementoPresupuesto>>(
                      MaterialPageRoute(
                        builder: (_) => PlantillaPantalla(
                          plantilla: Plantillas.ventanaCorrediza,
                          parametros: const ParametrosCalculo(),
                        ),
                      ),
                    );
                  },
                  child: const Text('abrir'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    // El hueco se dibuja y usa el traslape que el taller usó la vez pasada.
    expect(find.byKey(const Key('plantilla_vista')), findsOneWidget);
    // (150 + 6) / 2 - 4 = 74 ; 120 - 4 = 116
    expect(find.text('2 × 74.0 × 116.0 cm'), findsWidgets);

    // Tres hojas con un toque: (150 + 12) / 3 - 4 = 50.
    await tester.ensureVisible(find.byKey(const Key('plantilla_hojas_3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('plantilla_hojas_3')));
    await tester.pumpAndSettle();
    expect(find.text('3 × 50.0 × 116.0 cm'), findsWidgets);

    // Dos ventanas iguales: el doble de vidrios.
    await tester.ensureVisible(find.byKey(const Key('plantilla_iguales_mas')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('plantilla_iguales_mas')));
    await tester.pumpAndSettle();
    expect(find.text('6 × 50.0 × 116.0 cm'), findsWidgets);

    await tester.ensureVisible(find.byKey(const Key('plantilla_precio')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('plantilla_precio')), '500');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('plantilla_agregar')));
    await tester.pumpAndSettle();

    expect(resultado, hasLength(1));
    expect(resultado!.first.cantidad, 6);
    expect(resultado!.first.observaciones, contains('Hueco 150.0 × 120.0 cm'));
    expect(resultado!.first.observaciones, contains('2 iguales'));
    // Las holguras y las hojas se recuerdan para la próxima vez.
    expect(prefs.getDouble('plantilla_ventana_corrediza_traslape'), 6);
    expect(prefs.getDouble('plantilla_ventana_corrediza_hojas'), 3);
  });
}
