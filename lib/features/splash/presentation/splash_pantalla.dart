import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/firebase/firebase_inicializador.dart';
import '../../../core/preferencias/preferencias.dart';
import '../../../core/theme/fachada_theme.dart';
import '../../../core/widgets/cerro.dart';
import '../../../core/widgets/logo_app.dart';

/// Splash: el cerro va encendiendo sus ventanas mientras se inicializan
/// Firebase, las preferencias y la sesión; el router sale de aquí (con su
/// transición) en cuanto la sesión se conoce.
class SplashPantalla extends ConsumerStatefulWidget {
  const SplashPantalla({super.key});

  @override
  ConsumerState<SplashPantalla> createState() => _SplashPantallaState();
}

class _SplashPantallaState extends ConsumerState<SplashPantalla> with SingleTickerProviderStateMixin {
  late final AnimationController _luces = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))
    ..repeat(reverse: true);
  late final Animation<double> _curva = CurvedAnimation(parent: _luces, curve: Curves.easeInOut);

  @override
  void dispose() {
    _luces.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final arranque = ref.watch(arranqueProvider);
    // Con error las luces se quedan quietas (y la pantalla también).
    if (arranque.hasError || MediaQuery.disableAnimationsOf(context)) {
      _luces.stop();
    } else if (!_luces.isAnimating) {
      _luces.repeat(reverse: true);
    }
    final k = FachadaTheme.of(context);
    final t = Theme.of(context).textTheme;
    final noche = Theme.of(context).brightness == Brightness.dark;
    final alto = MediaQuery.sizeOf(context).height;

    return Scaffold(
      backgroundColor: k.cielo,
      body: Stack(
        children: [
          Positioned(left: 0, right: 0, top: alto * 0.20, height: 200, child: const Astro(tam: 84)),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: alto * 0.42,
            child: AnimatedBuilder(
              animation: _curva,
              builder: (_, _) => CustomPaint(
                painter: PintorCerro(
                  progreso: arranque.hasError ? 0 : 0.15 + 0.85 * _curva.value,
                  semilla: 27,
                  noche: noche,
                  luz: k.luz,
                  cielo: k.cielo,
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 40, 28, 28),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const LogoApp(tamano: 84),
                    const SizedBox(height: 20),
                    Text('Vidrín Cotiza', style: t.displayLarge?.copyWith(color: k.sobreCielo, height: 0.86)),
                    const SizedBox(height: 12),
                    Text('Cotiza vidrio y aluminio en minutos', style: t.titleMedium?.copyWith(color: k.sobreCielo)),
                    if (arranque.hasError) ...[
                      const SizedBox(height: 26),
                      Text(
                        FirebaseInicializador.mensajeError(arranque.error!),
                        key: const Key('splash_error'),
                        style: t.bodyLarge?.copyWith(color: k.sobreCielo, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: () => ref.invalidate(arranqueProvider),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Reintentar'),
                      ),
                    ] else
                      Semantics(label: 'Cargando', child: const SizedBox(height: 1)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
