import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import '../theme/fachada_theme.dart';
import 'animaciones.dart';
import 'fachada.dart';

/// Una pestaña de la barra inferior.
class DestinoBarra {
  const DestinoBarra(this.icono, this.iconoActivo, this.etiqueta);
  final IconData icono;
  final IconData iconoActivo;
  final String etiqueta;
}

/// Barra de navegación: una franja de tinta pegada al borde, como el
/// guardapolvo de la pantalla. La pestaña donde estás tiene la luz prendida
/// y al centro está la ventana de cruceta (que también es un «+») para
/// cotizar.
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

  /// Ventana encendida en medio de la barra (lo más usado: cotizar).
  final VoidCallback? accionCentral;
  final String etiquetaAccion;

  static const double alto = 70;
  static const double radio = 28;

  /// Cuánto sobresale la ventana central por arriba de la franja.
  static const double sobresale = 16;

  @override
  Widget build(BuildContext context) {
    final k = FachadaTheme.of(context);
    final abajo = MediaQuery.viewPaddingOf(context).bottom;
    final accion = accionCentral;
    final franja = Container(
      height: alto + abajo,
      padding: EdgeInsets.only(bottom: abajo),
      decoration: BoxDecoration(
        color: k.barra,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(radio)),
      ),
      child: Align(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                for (final (i, d) in destinos.indexed) ...[
                  // Hueco para la ventana central a la mitad de las pestañas.
                  if (accion != null && i == (destinos.length + 1) ~/ 2) const SizedBox(width: 72),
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
    );
    if (accion == null) return franja;
    void cotizar() {
      HapticFeedback.lightImpact();
      accion();
    }

    // El Stack es más alto que la franja para que la ventana reciba los
    // toques en toda su superficie.
    return SizedBox(
      width: double.infinity,
      height: alto + abajo + sobresale,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned(left: 0, right: 0, bottom: 0, child: franja),
          Semantics(
            button: true,
            label: etiquetaAccion,
            excludeSemantics: true,
            child: Tooltip(
              message: etiquetaAccion,
              child: GestureDetector(
                // PressableScale solo anima; el toque lo recibe el GestureDetector.
                behavior: HitTestBehavior.opaque,
                onTap: cotizar,
                child: PressableScale(
                  onTap: cotizar,
                  escala: 0.92,
                  child: Container(
                    key: const Key('barra_accion_central'),
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(color: k.barra, borderRadius: BorderRadius.circular(22)),
                    child: const VentanaMarca(tam: 58, marco: AppPalette.cal),
                  ),
                ),
              ),
            ),
          ),
        ],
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
    final k = FachadaTheme.of(context);
    final color = activa ? k.luz : k.sobreBarra.withValues(alpha: 0.72);
    return Semantics(
      selected: activa,
      button: true,
      label: destino.etiqueta,
      excludeSemantics: true,
      child: InkResponse(
        key: Key('nav_${destino.etiqueta}'),
        onTap: alTocar,
        radius: 44,
        child: SizedBox.expand(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: Icon(
                  activa ? destino.iconoActivo : destino.icono,
                  key: ValueKey(activa),
                  size: 25,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  destino.etiqueta,
                  maxLines: 1,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    height: 1.1,
                    color: activa ? k.sobreBarra : color,
                    fontWeight: activa ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
