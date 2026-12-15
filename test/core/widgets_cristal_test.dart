import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vidrio_presupuestos/core/theme/app_theme.dart';
import 'package:vidrio_presupuestos/core/widgets/botones.dart';
import 'package:vidrio_presupuestos/core/widgets/comunes.dart';
import 'package:vidrio_presupuestos/core/widgets/glass_card.dart';
import 'package:vidrio_presupuestos/core/widgets/primary_button.dart';
import 'package:vidrio_presupuestos/core/widgets/stat_card.dart';
import 'package:vidrio_presupuestos/features/presupuestos/domain/presupuesto.dart';
import 'package:vidrio_presupuestos/features/presupuestos/presentation/estado_chip.dart';
import 'package:vidrio_presupuestos/features/presupuestos/presentation/medida_visual.dart';

/// Los componentes de cristal se dibujan sin errores en claro y oscuro.
void main() {
  for (final (nombre, tema) in [
    ('claro', AppTheme.lightTheme),
    ('oscuro', AppTheme.darkTheme),
  ]) {
    testWidgets('componentes en tema $nombre', (tester) async {
      var toques = 0;
      await tester.pumpWidget(MaterialApp(
        theme: tema,
        home: Scaffold(
          body: ListView(padding: const EdgeInsets.all(16), children: [
            GlassCard(desenfocar: true, onTap: () => toques++, child: const Text('Vidrio')),
            const SizedBox(height: 8),
            const SizedBox(
              height: 160,
              child: StatCard(titulo: 'Pendientes', valor: '5', icono: Icons.hourglass_top),
            ),
            Wrap(children: [
              for (final e in EstadoPresupuesto.values) EstadoChip(e),
            ]),
            PrimaryButton(texto: 'Guardar', icono: Icons.save, onPressed: () => toques++),
            SecondaryButton(texto: 'Pieza a mano', icono: Icons.add, onPressed: () => toques++),
            Row(children: [
              GlassIconButton(
                  icono: Icons.arrow_back, tooltip: 'Atrás', onPressed: () => toques++),
              BotonFlotante(icono: Icons.add, texto: 'Nueva', onPressed: () => toques++),
            ]),
            const PrimaryButton(texto: 'Deshabilitado', onPressed: null),
            const MedidaVisual(anchoCm: 120, altoCm: 100, cantidad: 2),
            const SizedBox(height: 300, child: EstadoVacio(icono: Icons.inbox, titulo: 'Vacío')),
          ]),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Aprobada'), findsOneWidget);
      expect(find.text('Enviada'), findsOneWidget);
      await tester.tap(find.text('Vidrio'));
      await tester.tap(find.text('Guardar'));
      await tester.tap(find.text('Pieza a mano'));
      await tester.tap(find.byTooltip('Atrás'));
      await tester.tap(find.text('Nueva'));
      await tester.tap(find.text('Deshabilitado'));
      expect(toques, 5);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('la calculadora visual avisa si se pasa de la medida máxima',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: const Scaffold(
        body: SizedBox(
          width: 320,
          child: MedidaVisual(anchoCm: 500, altoCm: 100, maximoCm: 400),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Excede 400 cm'), findsOneWidget);
  });
}
