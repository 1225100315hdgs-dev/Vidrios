import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/cristal_theme.dart';
import 'animaciones.dart';

/// Botón flotante de cristal: píldora con el degradado de marca, sombra
/// suave, escala al presionar y texto que se oculta al hacer scroll si se
/// pasa [extendido] = false.
class BotonFlotante extends StatelessWidget {
  const BotonFlotante({
    super.key,
    required this.icono,
    required this.texto,
    required this.onPressed,
    this.heroTag,
    this.extendido = true,
  });

  final IconData icono;
  final String texto;
  final VoidCallback onPressed;
  final Object? heroTag;
  final bool extendido;

  @override
  Widget build(BuildContext context) {
    final k = CristalTheme.of(context);
    final t = Theme.of(context).textTheme;
    final boton = Semantics(
      button: true,
      label: texto,
      child: PressableScale(
        onTap: onPressed,
        escala: 0.94,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(colors: k.accion),
            boxShadow: [
              BoxShadow(
                color: k.accion.last.withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(28),
              onTap: onPressed,
              child: AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                      horizontal: extendido ? 20 : 16, vertical: 16),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(icono, color: k.sobreAccion),
                    if (extendido) ...[
                      const SizedBox(width: 10),
                      Text(texto,
                          style: t.titleSmall?.copyWith(
                              color: k.sobreAccion, fontWeight: FontWeight.w700)),
                    ],
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return heroTag == null ? boton : Hero(tag: heroTag!, child: boton);
  }
}

/// Botón secundario de vidrio: fondo translúcido con desenfoque, borde fino
/// y texto en el color principal. Para acciones que acompañan a la principal.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.texto,
    required this.onPressed,
    this.icono,
    this.expandido = true,
  });

  final String texto;
  final VoidCallback? onPressed;
  final IconData? icono;
  final bool expandido;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final k = CristalTheme.of(context);
    final borde = BorderRadius.circular(AppTheme.radio);
    final activo = onPressed != null;
    return Semantics(
      button: true,
      enabled: activo,
      child: PressableScale(
        onTap: onPressed,
        child: Opacity(
          opacity: activo ? 1 : 0.5,
          child: ClipRRect(
            borderRadius: borde,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Material(
                color: k.vidrio,
                shape: RoundedRectangleBorder(
                  borderRadius: borde,
                  side: BorderSide(color: c.primary.withValues(alpha: 0.35)),
                ),
                child: InkWell(
                  borderRadius: borde,
                  onTap: onPressed,
                  child: ConstrainedBox(
                    constraints:
                        const BoxConstraints(minHeight: AppTheme.alturaMinimaTactil),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Row(
                        mainAxisSize: expandido ? MainAxisSize.max : MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (icono != null) ...[
                            Icon(icono, color: c.primary, size: 20),
                            const SizedBox(width: 8),
                          ],
                          Flexible(
                            child: Text(texto,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                    color: c.primary, fontWeight: FontWeight.w700)),
                          ),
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

/// Botón de ícono redondo de vidrio (atrás, favorito, editar, borrar).
/// [destacado] lo pinta con el color principal.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icono,
    required this.tooltip,
    required this.onPressed,
    this.destacado = false,
    this.tamano = 48,
  });

  final IconData icono;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool destacado;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final k = CristalTheme.of(context);
    return Tooltip(
      message: tooltip,
      child: PressableScale(
        onTap: onPressed,
        escala: 0.9,
        child: Material(
          color: destacado ? c.primary : k.vidrio,
          shape: CircleBorder(
              side: BorderSide(color: destacado ? c.primary : k.bordeVidrio)),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(
              width: tamano,
              height: tamano,
              child: Icon(icono,
                  size: tamano * 0.46,
                  color: destacado ? c.onPrimary : c.onSurface,
                  semanticLabel: tooltip),
            ),
          ),
        ),
      ),
    );
  }
}
