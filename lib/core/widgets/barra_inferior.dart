import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../theme/iconos.dart';
import '../theme/showroom.dart';
import 'animaciones.dart';

/// Una pestaña de la barra inferior.
class DestinoBarra {
  const DestinoBarra(this.icono, this.etiqueta);
  final IconData icono;
  final String etiqueta;
}

/// Barra de navegación: una hoja de vidrio que flota sobre la página y deja
/// pasar, borroso, lo que hay detrás. Al centro, el botón para cotizar.
///
/// Cada pestaña tiene la llave `nav_<etiqueta>`.
class BarraInferior extends StatelessWidget {
  const BarraInferior({
    super.key,
    required this.destinos,
    required this.indice,
    required this.alElegir,
    this.accionCentral,
    this.etiquetaAccion = 'Nueva cotización',
  });

  final List<DestinoBarra> destinos;
  final int indice;
  final ValueChanged<int> alElegir;

  /// Botón en medio de la barra (lo más usado: cotizar).
  final VoidCallback? accionCentral;
  final String etiquetaAccion;

  static const double alto = 66;

  /// Aire entre la barra y la orilla de abajo.
  static const double aire = 12;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final abajo = MediaQuery.viewPaddingOf(context).bottom;
    final accion = accionCentral;
    const radio = BorderRadius.all(Radius.circular(alto / 2));
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, abajo > 0 ? abajo + 6 : aire),
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: DecoratedBox(
            decoration: BoxDecoration(borderRadius: radio, boxShadow: k.sombraFlotante),
            child: ClipRRect(
              borderRadius: radio,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Material(
                  color: k.hoja.withValues(alpha: k.noche ? 0.84 : 0.86),
                  shape: RoundedRectangleBorder(
                    borderRadius: radio,
                    side: BorderSide(color: k.noche ? k.linea : k.hoja),
                  ),
                  child: SizedBox(
                    height: alto,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(
                        children: [
                          for (final (i, d) in destinos.indexed) ...[
                            if (accion != null && i == (destinos.length + 1) ~/ 2)
                              _BotonCentral(etiqueta: etiquetaAccion, onTap: accion),
                            Expanded(
                              child: _Pestana(
                                destino: d,
                                activa: i == indice,
                                alTocar: () {
                                  if (i != indice) HapticFeedback.selectionClick();
                                  alElegir(i);
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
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

class _BotonCentral extends StatelessWidget {
  const _BotonCentral({required this.etiqueta, required this.onTap});
  final String etiqueta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    void tocar() {
      HapticFeedback.lightImpact();
      onTap();
    }

    return Semantics(
      button: true,
      label: etiqueta,
      excludeSemantics: true,
      child: Tooltip(
        message: etiqueta,
        child: GestureDetector(
          // PressableScale solo anima; el toque lo recibe el GestureDetector.
          behavior: HitTestBehavior.opaque,
          onTap: tocar,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: PressableScale(
              onTap: tocar,
              escala: 0.92,
              child: Container(
                key: const Key('barra_accion_central'),
                width: 54,
                height: 54,
                decoration: BoxDecoration(color: k.accion, shape: BoxShape.circle),
                child: Icon(Iconos.mas, color: k.sobreAccion, size: 25),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pestana extends StatelessWidget {
  const _Pestana({required this.destino, required this.activa, required this.alTocar});
  final DestinoBarra destino;
  final bool activa;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final color = activa ? k.tinta : k.tenue;
    return Semantics(
      selected: activa,
      button: true,
      label: destino.etiqueta,
      excludeSemantics: true,
      child: InkResponse(
        key: Key('nav_${destino.etiqueta}'),
        onTap: alTocar,
        radius: 40,
        child: SizedBox.expand(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(destino.icono, size: 21, color: color),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  destino.etiqueta,
                  maxLines: 1,
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(height: 1.1, color: color, fontWeight: activa ? FontWeight.w600 : FontWeight.w500),
                ),
              ),
              const SizedBox(height: 3),
              // Un canto corto bajo la pestaña donde estás.
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                width: activa ? 16 : 0,
                height: 2.5,
                decoration: BoxDecoration(
                  color: k.vidrio,
                  borderRadius: BorderRadius.circular(2),
                  boxShadow: k.noche && activa
                      ? [BoxShadow(color: k.vidrio.withValues(alpha: 0.8), blurRadius: 7)]
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
