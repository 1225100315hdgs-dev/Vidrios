import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/firebase/firebase_inicializador.dart';
import '../../../core/preferencias/preferencias.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/logo_app.dart';
import '../../../core/widgets/pieza.dart';

/// Splash: el logotipo, la sala con sus piezas y un reflejo que recorre el
/// canto de un vidrio mientras se inicializan Firebase, las preferencias y la
/// sesión; el router sale de aquí (con su transición) en cuanto la sesión se
/// conoce.
class SplashPantalla extends ConsumerStatefulWidget {
  const SplashPantalla({super.key});

  @override
  ConsumerState<SplashPantalla> createState() => _SplashPantallaState();
}

class _SplashPantallaState extends ConsumerState<SplashPantalla> with SingleTickerProviderStateMixin {
  late final AnimationController _reflejo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..repeat();

  @override
  void dispose() {
    _reflejo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final arranque = ref.watch(arranqueProvider);
    // Con error el reflejo se queda quieto (y la pantalla también).
    if (arranque.hasError || MediaQuery.disableAnimationsOf(context)) {
      _reflejo.stop();
    } else if (!_reflejo.isAnimating) {
      _reflejo.repeat();
    }
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, caja) {
          // Las piezas ocupan la mitad de abajo, sin llegar al texto.
          final ancho = [caja.maxWidth * 1.3, 720.0, caja.maxHeight * 0.65].reduce(math.min);
          final alto = ancho / 1.3;
          return Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [k.pagina, k.fondoAlto, k.pagina],
                      stops: const [0.3, 0.72, 1],
                    ),
                  ),
                ),
              ),
              // En un teléfono chico, el mensaje de error necesita todo el lugar.
              if (!arranque.hasError || caja.maxHeight >= 700)
                Positioned(
                  left: (caja.maxWidth - ancho) / 2,
                  bottom: caja.maxHeight * 0.05,
                  width: ancho,
                  height: alto,
                  child: const ImagenPieza('inicio', ajuste: BoxFit.fill),
                ),
              SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 48, 28, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const LogoApp(tamano: 76),
                      const SizedBox(height: 18),
                      Text('Vidrín Cotiza', style: t.displayMedium),
                      const SizedBox(height: 2),
                      Text('Cotiza vidrio y aluminio en minutos', style: t.bodyLarge?.copyWith(color: k.tenue)),
                      if (arranque.hasError) ...[
                        const SizedBox(height: 24),
                        Text(
                          FirebaseInicializador.mensajeError(arranque.error!),
                          key: const Key('splash_error'),
                          style: t.bodyLarge,
                        ),
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          onPressed: () => ref.invalidate(arranqueProvider),
                          icon: const Icon(Iconos.sincronizar),
                          label: const Text('Reintentar'),
                        ),
                      ] else ...[
                        const SizedBox(height: 24),
                        Semantics(
                          label: 'Cargando',
                          child: CustomPaint(
                            size: const Size(132, 4),
                            painter: _PintorReflejo(avance: _reflejo, base: k.marcado, luz: k.vidrio),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// El canto de un vidrio con un reflejo que lo recorre.
class _PintorReflejo extends CustomPainter {
  _PintorReflejo({required this.avance, required this.base, required this.luz}) : super(repaint: avance);
  final Animation<double> avance;
  final Color base;
  final Color luz;

  @override
  void paint(Canvas canvas, Size s) {
    final canto = RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(s.height / 2));
    canvas
      ..drawRRect(canto, Paint()..color = base)
      ..clipRRect(canto);
    final largo = s.width * 0.42;
    final x = -largo + (s.width + largo) * Curves.easeInOut.transform(avance.value);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x, 0, largo, s.height), Radius.circular(s.height / 2)),
      Paint()..color = luz,
    );
  }

  @override
  bool shouldRepaint(_PintorReflejo o) => o.base != base || o.luz != luz;
}
