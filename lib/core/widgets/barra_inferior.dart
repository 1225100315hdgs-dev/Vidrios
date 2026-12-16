import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../theme/cristal_theme.dart';

/// Una pestaña de la barra inferior.
class DestinoBarra {
  const DestinoBarra(this.icono, this.iconoActivo, this.etiqueta);
  final IconData icono;
  final IconData iconoActivo;
  final String etiqueta;
}

/// Barra inferior flotante y compacta (cápsula de vidrio de 60 px).
///
/// La pestaña activa se ve como una pastilla con ícono y nombre; las demás
/// solo con su ícono (y su nombre para lectores de pantalla). Cada pestaña
/// tiene la llave `nav_<etiqueta>`.
class BarraInferior extends StatelessWidget {
  const BarraInferior({
    super.key,
    required this.destinos,
    required this.indice,
    required this.alElegir,
  });

  final List<DestinoBarra> destinos;
  final int indice;
  final ValueChanged<int> alElegir;

  static const double alto = 60;
  static const double radio = 30;

  @override
  Widget build(BuildContext context) {
    final k = CristalTheme.of(context);
    final abajo = MediaQuery.viewPaddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 4, 16, 10 + abajo),
      // heightFactor: 1 → toma solo el alto de la cápsula (un Center se
      // estiraría a toda la pantalla como bottomNavigationBar).
      child: Align(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radio),
              boxShadow: k.sombra,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radio),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: k.desenfoque, sigmaY: k.desenfoque),
                child: Container(
                  height: alto,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: k.vidrio,
                    borderRadius: BorderRadius.circular(radio),
                    border: Border.all(color: k.bordeVidrio),
                  ),
                  child: Row(children: [
                    for (final (i, d) in destinos.indexed)
                      Expanded(
                        flex: i == indice ? 5 : 3,
                        child: _Pestana(
                          destino: d,
                          activa: i == indice,
                          alTocar: () {
                            if (i != indice) HapticFeedback.selectionClick();
                            alElegir(i);
                          },
                        ),
                      ),
                  ]),
                ),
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
    final c = Theme.of(context).colorScheme;
    final color = activa ? c.primary : c.onSurfaceVariant;
    return Semantics(
      selected: activa,
      button: true,
      label: destino.etiqueta,
      excludeSemantics: true,
      child: Tooltip(
        message: destino.etiqueta,
        child: InkWell(
          key: Key('nav_${destino.etiqueta}'),
          borderRadius: BorderRadius.circular(22),
          onTap: alTocar,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              height: 42,
              padding: EdgeInsets.symmetric(horizontal: activa ? 14 : 8),
              decoration: BoxDecoration(
                color: activa ? c.primary.withValues(alpha: 0.16) : Colors.transparent,
                borderRadius: BorderRadius.circular(21),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(activa ? destino.iconoActivo : destino.icono, size: 22, color: color),
                if (activa) ...[
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      destino.etiqueta,
                      maxLines: 1,
                      overflow: TextOverflow.fade,
                      softWrap: false,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: color,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
