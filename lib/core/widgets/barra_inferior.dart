import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../theme/cristal_theme.dart';
import 'animaciones.dart';
import 'prisma.dart';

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
    this.accionCentral,
    this.etiquetaAccion = 'Nueva cotización',
  });

  final List<DestinoBarra> destinos;
  final int indice;
  final ValueChanged<int> alElegir;

  /// Botón redondo ámbar en medio de la barra (lo más usado: cotizar).
  final VoidCallback? accionCentral;
  final String etiquetaAccion;

  static const double alto = 60;
  static const double radio = 30;

  /// Con botón central o 4 pestañas o más, todas muestran ícono y nombre
  /// abajo (en la pastilla ancha el nombre largo se cortaba).
  bool get _compacta => accionCentral != null || destinos.length >= 4;

  /// Cuánto sobresale el botón central por arriba de la cápsula.
  static const double sobresale = 18;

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
          child: _conBotonCentral(
            context,
            DecoratedBox(
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(radio), boxShadow: k.sombra),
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
                    child: Row(
                      children: [
                        for (final (i, d) in destinos.indexed) ...[
                          // Hueco para el botón central a la mitad de las pestañas.
                          if (accionCentral != null && i == (destinos.length + 1) ~/ 2) const SizedBox(width: 64),
                          Expanded(
                            flex: _compacta ? 1 : (i == indice ? 5 : 3),
                            child: _Pestana(
                              destino: d,
                              activa: i == indice,
                              compacta: _compacta,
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
    );
  }

  /// Pone el botón central encima de la cápsula. El Stack es más alto que la
  /// cápsula para que el botón reciba los toques en toda su superficie.
  Widget _conBotonCentral(BuildContext context, Widget capsula) {
    final accion = accionCentral;
    if (accion == null) return capsula;
    final k = CristalTheme.of(context);
    return SizedBox(
      height: alto + sobresale,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          capsula,
          Positioned(
            top: 0,
            child: Semantics(
              button: true,
              label: etiquetaAccion,
              excludeSemantics: true,
              child: Tooltip(
                message: etiquetaAccion,
                child: GestureDetector(
                  // PressableScale solo anima; el toque lo recibe el GestureDetector.
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    accion();
                  },
                  child: PressableScale(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      accion();
                    },
                    child: Container(
                      key: const Key('barra_accion_central'),
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: k.accion,
                        ),
                        border: Border.all(color: Theme.of(context).colorScheme.surface, width: 4),
                        boxShadow: [
                          BoxShadow(
                            color: k.accion.last.withValues(alpha: 0.45),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Icon(Icons.add_rounded, size: 30, color: k.sobreAccion),
                    ),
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
  const _Pestana({required this.destino, required this.activa, required this.alTocar, this.compacta = false});
  final DestinoBarra destino;
  final bool activa;

  /// Con botón central hay menos espacio: todas muestran ícono y nombre
  /// chiquito abajo (más claro que solo íconos).
  final bool compacta;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final color = activa ? c.primary : c.onSurfaceVariant;
    if (compacta) return _vertical(context, color);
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
              padding: EdgeInsets.symmetric(horizontal: activa && !compacta ? 14 : 10),
              decoration: BoxDecoration(
                gradient: activa ? degradadoPrisma(opacidad: 0.22) : null,
                borderRadius: BorderRadius.circular(21),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(activa ? destino.iconoActivo : destino.icono, size: 22, color: color),
                  if (activa && !compacta) ...[
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        destino.etiqueta,
                        maxLines: 1,
                        overflow: TextOverflow.fade,
                        softWrap: false,
                        style: Theme.of(context).textTheme.labelLarge
                            ?.copyWith(color: color, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _vertical(BuildContext context, Color color) {
    return Semantics(
      selected: activa,
      button: true,
      label: destino.etiqueta,
      excludeSemantics: true,
      child: InkWell(
        key: Key('nav_${destino.etiqueta}'),
        borderRadius: BorderRadius.circular(22),
        onTap: alTocar,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              width: 44,
              height: 28,
              decoration: BoxDecoration(
                gradient: activa ? degradadoPrisma(opacidad: 0.26) : null,
                borderRadius: BorderRadius.circular(14),
                boxShadow: activa
                    ? [BoxShadow(color: prismaColores.first.withValues(alpha: 0.28), blurRadius: 12)]
                    : null,
              ),
              child: Icon(activa ? destino.iconoActivo : destino.icono, size: 21, color: color),
            ),
            const SizedBox(height: 2),
            Text(
              destino.etiqueta,
              maxLines: 1,
              overflow: TextOverflow.fade,
              softWrap: false,
              style: TextStyle(
                fontSize: 10.5,
                height: 1.1,
                color: color,
                fontWeight: activa ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
