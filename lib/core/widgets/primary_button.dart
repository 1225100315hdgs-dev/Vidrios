import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/cristal_theme.dart';
import 'animaciones.dart';

/// Botón principal con degradado ámbar (color de acción), escala al presionar y estado de
/// carga. Úsalo para la acción más importante de cada pantalla.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.texto,
    required this.onPressed,
    this.icono,
    this.cargando = false,
    this.expandido = true,
  });

  final String texto;
  final VoidCallback? onPressed;
  final IconData? icono;
  final bool cargando;
  final bool expandido;

  @override
  Widget build(BuildContext context) {
    final k = CristalTheme.of(context);
    final activo = onPressed != null && !cargando;
    final borde = BorderRadius.circular(AppTheme.radio);
    final contenido = Row(
      mainAxisSize: expandido ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (cargando)
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: k.sobreAccion),
          )
        else if (icono != null)
          Icon(icono, color: k.sobreAccion, size: 22),
        if (cargando || icono != null) const SizedBox(width: 10),
        Flexible(
          child: Text(
            texto,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(color: k.sobreAccion, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      enabled: activo,
      child: PressableScale(
        onTap: activo ? onPressed : null,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: activo || cargando ? 1 : 0.5,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: borde,
              gradient: LinearGradient(colors: k.accion),
              boxShadow: activo ? k.sombra : null,
            ),
            child: Stack(
              // passthrough: el botón se mide igual que antes del brillo.
              fit: StackFit.passthrough,
              children: [
                // Brillo de vidrio: luz arriba que se desvanece a la mitad y
                // un canto claro, para que el botón se vea con volumen.
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: borde,
                        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.center,
                          colors: [Colors.white.withValues(alpha: 0.30), Colors.white.withValues(alpha: 0)],
                        ),
                      ),
                    ),
                  ),
                ),
                Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    borderRadius: borde,
                    onTap: activo ? onPressed : null,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: AppTheme.alturaMinimaTactil),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: contenido,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
