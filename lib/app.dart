import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'core/theme/acentos.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/barras_sistema.dart';
import 'core/theme/theme_mode_provider.dart';
import 'core/utilidades/dinero.dart';
import 'features/configuracion/data/configuracion_repositorio.dart';

class VidrioApp extends ConsumerWidget {
  const VidrioApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // La moneda elegida en Ajustes se aplica a todos los importes.
    Dinero.moneda = Moneda.desdeCodigo(ref.watch(configuracionActualProvider).moneda);
    return MaterialApp.router(
      title: 'Vidrín Cotiza',
      debugShowCheckedModeBanner: false,
      // Color y accesorio de Vidrín que se ganaron como premio.
      theme: AppTheme.tema(
        Brightness.light,
        acento: ref.watch(acentoProvider),
        accesorio: ref.watch(accesorioVidrinProvider),
      ),
      darkTheme: AppTheme.tema(
        Brightness.dark,
        acento: ref.watch(acentoProvider),
        accesorio: ref.watch(accesorioVidrinProvider),
      ),
      themeMode: ref.watch(themeModeProvider),
      // MaterialApp envuelve todo en un AnimatedTheme: con esto el cambio de
      // claro a oscuro (incluida la extensión FachadaTheme) es gradual.
      themeAnimationDuration: const Duration(milliseconds: 450),
      themeAnimationCurve: Curves.easeInOutCubic,
      // Español de México para textos de Material (fechas, botones, etc.).
      locale: const Locale('es', 'MX'),
      supportedLocales: const [Locale('es', 'MX'), Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
      // La hora y la batería se leen de día y de noche, también en las
      // pantallas que no llevan barra de título.
      builder: (context, hijo) =>
          BarrasSistema(fondo: Theme.of(context).colorScheme.surface, child: hijo ?? const SizedBox.shrink()),
    );
  }
}
