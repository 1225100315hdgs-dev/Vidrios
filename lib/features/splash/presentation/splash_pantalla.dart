import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/firebase/firebase_inicializador.dart';
import '../../../core/preferencias/preferencias.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/widgets/logo_app.dart';
import '../../../core/widgets/prisma.dart';

/// Splash: el logotipo aparece con un fundido y un reflejo de luz cruza el
/// vidrio. Se ve mientras se inicializan Firebase, las preferencias y la
/// sesión; el router sale de aquí (con su transición) en cuanto la sesión se
/// conoce.
class SplashPantalla extends ConsumerStatefulWidget {
  const SplashPantalla({super.key});

  @override
  ConsumerState<SplashPantalla> createState() => _SplashPantallaState();
}

class _SplashPantallaState extends ConsumerState<SplashPantalla>
    with TickerProviderStateMixin {
  late final AnimationController _entrada = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700))
    ..forward();
  late final AnimationController _reflejo = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600))
    ..repeat();

  @override
  void dispose() {
    _entrada.dispose();
    _reflejo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final arranque = ref.watch(arranqueProvider);
    // Con error, el reflejo se detiene (y la pantalla queda quieta).
    if (arranque.hasError) {
      _reflejo.stop();
    } else if (!_reflejo.isAnimating) {
      _reflejo.repeat();
    }
    final c = Theme.of(context).colorScheme;
    final k = CristalTheme.of(context);
    final t = Theme.of(context).textTheme;
    final sobreDegradado = c.brightness == Brightness.dark ? c.onSurface : c.onPrimary;
    final aparece = CurvedAnimation(parent: _entrada, curve: Curves.easeOutCubic);
    final sinAnimacion = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: k.encabezado,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: FadeTransition(
                opacity: aparece,
                child: ScaleTransition(
                  scale: Tween(begin: 0.92, end: 1.0).animate(aparece),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedBuilder(
                        animation: _reflejo,
                        child: const LogoApp(tamano: 132),
                        builder: (context, logo) => sinAnimacion
                            ? logo!
                            : ShaderMask(
                                blendMode: BlendMode.srcATop,
                                shaderCallback: (r) {
                                  final x = -1.5 + 3 * _reflejo.value;
                                  return LinearGradient(
                                    begin: Alignment(x - 0.6, -1),
                                    end: Alignment(x + 0.6, 1),
                                    colors: [
                                      k.brillo.withValues(alpha: 0),
                                      sobreDegradado.withValues(alpha: 0.55),
                                      k.brillo.withValues(alpha: 0),
                                    ],
                                    stops: const [0.35, 0.5, 0.65],
                                  ).createShader(r);
                                },
                                child: logo,
                              ),
                      ),
                      const SizedBox(height: 24),
                      Text('Vidrín Cotiza',
                          textAlign: TextAlign.center,
                          style: t.headlineMedium?.copyWith(
                              color: sobreDegradado, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
                      const SizedBox(height: 10),
                      const LineaPrisma(ancho: 44, alto: 4),
                      const SizedBox(height: 10),
                      Text('Cotiza vidrio y aluminio en minutos',
                          textAlign: TextAlign.center,
                          style: t.bodyLarge?.copyWith(
                              color: sobreDegradado.withValues(alpha: 0.9))),
                      const SizedBox(height: 40),
                      if (arranque.hasError) ...[
                        Icon(Icons.cloud_off_rounded, color: sobreDegradado, size: 40),
                        const SizedBox(height: 12),
                        Text(
                          FirebaseInicializador.mensajeError(arranque.error!),
                          key: const Key('splash_error'),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: sobreDegradado),
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: c.surface,
                            foregroundColor: c.primary,
                          ),
                          onPressed: () => ref.invalidate(arranqueProvider),
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Reintentar'),
                        ),
                      ] else
                        SizedBox(
                          width: 32,
                          height: 32,
                          child: CircularProgressIndicator(
                            color: sobreDegradado,
                            strokeWidth: 3,
                            semanticsLabel: 'Cargando',
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
