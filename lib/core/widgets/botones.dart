import 'package:material_ui/material_ui.dart';

import '../theme/fachada_theme.dart';
import 'animaciones.dart';

/// Botón flotante: píldora de tinta con la luz a la izquierda. Es lo único
/// de la pantalla que lleva sombra, porque de verdad flota sobre la lista.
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

  /// Con false se recoge y solo deja la luz con el ícono.
  final bool extendido;

  @override
  Widget build(BuildContext context) {
    final k = FachadaTheme.of(context);
    final t = Theme.of(context).textTheme;
    final boton = Semantics(
      button: true,
      label: texto,
      child: PressableScale(
        onTap: onPressed,
        escala: 0.94,
        child: DecoratedBox(
          decoration: ShapeDecoration(shape: const StadiumBorder(), shadows: k.sombra),
          child: Material(
            color: k.tinta,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(7, 7, extendido ? 24 : 7, 7),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(color: k.luz, shape: BoxShape.circle),
                        child: Icon(icono, color: k.sobreLuz, size: 24),
                      ),
                      if (extendido) ...[
                        const SizedBox(width: 12),
                        Text(texto, style: t.titleMedium?.copyWith(color: k.sobreTinta)),
                      ],
                    ],
                  ),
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

/// Botón secundario: píldora de tono suave, para lo que acompaña a la acción
/// principal.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({super.key, required this.texto, required this.onPressed, this.icono, this.expandido = true});

  final String texto;
  final VoidCallback? onPressed;
  final IconData? icono;
  final bool expandido;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final activo = onPressed != null;
    final tinta = activo ? c.onSurface : c.onSurfaceVariant.withValues(alpha: 0.7);
    return Semantics(
      button: true,
      enabled: activo,
      child: PressableScale(
        onTap: onPressed,
        child: Material(
          color: c.surfaceContainerHigh,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 54),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  mainAxisSize: expandido ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icono != null) ...[Icon(icono, color: tinta, size: 21), const SizedBox(width: 10)],
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          texto,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(color: tinta, height: 1.2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Botón de solo ícono en un cuadro redondeado (atrás, favorito, editar).
/// [destacado] lo prende: tinta con el ícono en luz.
class BotonIcono extends StatelessWidget {
  const BotonIcono({
    super.key,
    required this.icono,
    required this.tooltip,
    required this.onPressed,
    this.destacado = false,
    this.tamano = 48,
    this.color,
  });

  final IconData icono;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool destacado;
  final double tamano;

  /// Fondo propio (por ejemplo, encima de una foto).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final k = FachadaTheme.of(context);
    return Tooltip(
      message: tooltip,
      child: PressableScale(
        onTap: onPressed,
        escala: 0.9,
        child: Material(
          color: destacado ? k.tinta : (color ?? c.surfaceContainerHigh),
          borderRadius: BorderRadius.circular(tamano * 0.36),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox(
              width: tamano,
              height: tamano,
              child: Icon(
                icono,
                size: tamano * 0.48,
                color: destacado
                    ? (Theme.of(context).brightness == Brightness.dark ? k.sobreTinta : k.luz)
                    : c.onSurface,
                semanticLabel: tooltip,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
