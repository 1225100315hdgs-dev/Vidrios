import 'package:material_ui/material_ui.dart';

import '../theme/showroom.dart';
import 'animaciones.dart';

/// Botón flotante: píldora con su ícono, sobre la lista.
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

  /// Con false se recoge y solo deja el ícono.
  final bool extendido;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    final boton = Semantics(
      button: true,
      label: texto,
      child: PressableScale(
        onTap: onPressed,
        escala: 0.94,
        child: DecoratedBox(
          decoration: ShapeDecoration(shape: const StadiumBorder(), shadows: k.sombraFlotante),
          child: Material(
            color: k.accion,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(18, 18, extendido ? 24 : 18, 18),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icono, color: k.sobreAccion, size: 21),
                      if (extendido) ...[
                        const SizedBox(width: 10),
                        Text(texto, style: t.titleMedium?.copyWith(color: k.sobreAccion, height: 1.2)),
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

/// Botón secundario: píldora de vidrio, para lo que acompaña a la acción
/// principal.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({super.key, required this.texto, required this.onPressed, this.icono, this.expandido = true});

  final String texto;
  final VoidCallback? onPressed;
  final IconData? icono;
  final bool expandido;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final activo = onPressed != null;
    final tinta = activo ? k.tinta : k.tenue;
    return Semantics(
      button: true,
      enabled: activo,
      child: PressableScale(
        onTap: onPressed,
        child: Material(
          color: k.relleno,
          shape: StadiumBorder(side: k.noche && !k.dentroDeHoja ? BorderSide(color: k.linea) : BorderSide.none),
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
                    if (icono != null) ...[Icon(icono, color: tinta, size: 20), const SizedBox(width: 9)],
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

/// Botón de solo ícono en un círculo (buscar, favorito, editar). [destacado]
/// lo marca como la acción principal o como prendido.
class BotonIcono extends StatelessWidget {
  const BotonIcono({
    super.key,
    required this.icono,
    required this.tooltip,
    required this.onPressed,
    this.destacado = false,
    this.tamano = 44,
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
    final k = Showroom.of(context);
    return Tooltip(
      message: tooltip,
      child: PressableScale(
        onTap: onPressed,
        escala: 0.9,
        // El círculo mide 44, pero se toca en 48.
        child: Padding(
          padding: EdgeInsets.all(tamano < 48 ? (48 - tamano) / 2 : 0),
          child: Material(
            color: destacado ? k.accion : (color ?? k.relleno),
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: SizedBox(
                width: tamano,
                height: tamano,
                child: Icon(
                  icono,
                  size: tamano * 0.46,
                  color: destacado ? k.sobreAccion : (onPressed == null ? k.tenue : k.tinta),
                  semanticLabel: tooltip,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
