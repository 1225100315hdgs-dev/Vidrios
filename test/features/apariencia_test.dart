import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vidrio_presupuestos/core/preferencias/preferencias.dart';
import 'package:vidrio_presupuestos/core/theme/acentos.dart';
import 'package:vidrio_presupuestos/core/theme/app_theme.dart';
import 'package:vidrio_presupuestos/core/theme/theme_mode_provider.dart';
import 'package:vidrio_presupuestos/features/mas/presentation/apariencia.dart';
import 'package:vidrio_presupuestos/features/metas/data/metas_provider.dart';

void main() {
  testWidgets('Apariencia: vista previa de cada modo y colores gratis o con candado', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          preferenciasProvider.overrideWithValue(prefs),
          resumenPremiosProvider.overrideWithValue(const ResumenPremios([], null, {}, [])),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(body: SingleChildScrollView(child: SeccionApariencia())),
        ),
      ),
    );
    expect(find.text('Automático'), findsOneWidget);
    expect(find.text('Claro'), findsOneWidget);
    expect(find.text('Oscuro'), findsOneWidget);

    await tester.tap(find.byKey(const Key('modo_light')));
    await tester.pumpAndSettle();
    expect(prefs.getString(ThemeModeNotifier.clave), 'light');

    // Un color gratis se aplica; uno de premio sigue bloqueado.
    await tester.tap(find.byKey(const Key('color_menta')));
    await tester.pumpAndSettle();
    expect(prefs.getString(AcentoNotifier.clave), 'menta');
    await tester.tap(find.byKey(const Key('color_rubi')), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(prefs.getString(AcentoNotifier.clave), 'menta');
  });
}
