import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/showroom.dart';
import 'pieza.dart';

/// La sala de la vidriería con sus piezas de vidrio, para las portadas. Arriba
/// va [encima] (el saludo o el nombre de la app), que ocupa [espacio]; abajo se
/// desvanece hacia la página.
class SalaVidrio extends StatelessWidget {
  const SalaVidrio({super.key, required this.arriba, required this.espacio, required this.encima});

  /// Dónde empieza [encima] (ya con la barra de estado del teléfono).
  final double arriba;

  /// Alto que se reserva antes de las piezas.
  final double espacio;
  final Widget encima;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final transparente = k.pagina.withValues(alpha: 0);
    return LayoutBuilder(
      builder: (context, caja) {
        // En pantallas bajas (o acostadas) se achica para que quepa lo de abajo.
        final ancho = [caja.maxWidth * 1.16, 560.0, MediaQuery.sizeOf(context).height * 0.6].reduce(math.min);
        final alto = ancho / 1.3;
        return SizedBox(
          height: arriba + espacio + alto * 0.9,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [k.pagina, k.fondoAlto, k.pagina],
                      stops: const [0.1, 0.6, 1],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: (caja.maxWidth - ancho) / 2 - ancho * 0.03,
                top: arriba + espacio,
                width: ancho,
                height: alto,
                child: const ImagenPieza('inicio', ajuste: BoxFit.fill),
              ),
              // El piso se pierde poco a poco, sin que se note dónde acaba.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 64,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [transparente, k.pagina],
                    ),
                  ),
                ),
              ),
              Positioned(left: 24, right: 12, top: arriba, child: encima),
            ],
          ),
        );
      },
    );
  }
}
