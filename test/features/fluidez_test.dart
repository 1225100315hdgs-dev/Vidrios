import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vidrio_presupuestos/core/theme/app_theme.dart';
import 'package:vidrio_presupuestos/core/widgets/encabezado.dart';
import 'package:vidrio_presupuestos/features/presupuestos/domain/presupuesto.dart';
import 'package:vidrio_presupuestos/features/presupuestos/presentation/recorrido_cotizacion.dart';

void main() {
  test('el recorrido ubica cada estado en su paso', () {
    expect(RecorridoCotizacion.paso(EstadoPresupuesto.borrador), 0);
    expect(RecorridoCotizacion.paso(EstadoPresupuesto.pendiente), 0);
    expect(RecorridoCotizacion.paso(EstadoPresupuesto.enviado), 1);
    expect(RecorridoCotizacion.paso(EstadoPresupuesto.vencido), 1);
    expect(RecorridoCotizacion.paso(EstadoPresupuesto.aceptado), 2);
    expect(RecorridoCotizacion.esFinMalo(EstadoPresupuesto.rechazado), isTrue);
    expect(RecorridoCotizacion.esFinMalo(EstadoPresupuesto.aceptado), isFalse);
  });

  testWidgets('recorrido: rechazada termina en rojo con su nombre', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const Scaffold(body: RecorridoCotizacion(estado: EstadoPresupuesto.rechazado)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Creada'), findsOneWidget);
    expect(find.text('Enviada'), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('recorrido_2'))).data, 'Rechazada');
  });

  testWidgets('el avatar vuela de la lista al detalle sin errores', (tester) async {
    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: nav,
        theme: AppTheme.darkTheme,
        home: const Scaffold(
          body: HeroSuave(
            etiqueta: 'cliente_1',
            child: SizedBox(width: 44, height: 44, child: Text('AL')),
          ),
        ),
      ),
    );
    nav.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(
          body: Center(
            child: HeroSuave(
              etiqueta: 'cliente_1',
              child: SizedBox(width: 72, height: 72, child: Text('AL')),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(find.text('AL'), findsOneWidget);
  });
}
