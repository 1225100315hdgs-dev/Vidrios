import 'package:material_ui/material_ui.dart';

import '../theme/fachada_theme.dart';
import 'animaciones.dart';

/// Botón de la acción más importante de la pantalla: píldora de tinta con el
/// ícono dentro de una luz encendida a la derecha.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.texto,
    required this.onPressed,
    this.icono,
    this.cargando = false,
    this.expandido = true,
    this.enBarra = false,
  });

  final String texto;
  final VoidCallback? onPressed;
  final IconData? icono;
  final bool cargando;
  final bool expandido;

  /// Dentro de la barra de tinta los colores se invierten: la píldora es la
  /// luz y el ícono va en tinta.
  final bool enBarra;

  static const double alto = 60;

  @override
  Widget build(BuildContext context) {
    final k = FachadaTheme.of(context);
    final c = Theme.of(context).colorScheme;
    final activo = onPressed != null && !cargando;
    final apagado = !activo && !cargando;
    final conLuz = icono != null || cargando;
    final fondo = enBarra ? k.luz : k.tinta;
    final foco = enBarra ? k.sobreLuz : k.luz;
    final sobreFoco = enBarra ? k.luz : k.sobreLuz;
    final tinta = apagado ? c.onSurfaceVariant : (enBarra ? k.sobreLuz : k.sobreTinta);
    // En pantallas angostas el texto se achica un poco; nunca se corta.
    final etiqueta = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        texto,
        maxLines: 1,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(color: tinta, height: 1.2),
      ),
    );
    return Semantics(
      button: true,
      enabled: activo,
      child: PressableScale(
        onTap: activo ? onPressed : null,
        child: Material(
          color: apagado ? c.surfaceContainerHigh : fondo,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: activo ? onPressed : null,
            child: SizedBox(
              height: alto,
              child: Padding(
                padding: EdgeInsets.only(left: 26, right: conLuz ? 7 : 26),
                child: Row(
                  mainAxisSize: expandido ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: conLuz ? MainAxisAlignment.start : MainAxisAlignment.center,
                  children: [
                    if (conLuz && expandido) Expanded(child: etiqueta) else Flexible(child: etiqueta),
                    if (conLuz) ...[
                      const SizedBox(width: 14),
                      Container(
                        width: alto - 14,
                        height: alto - 14,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: apagado ? c.surfaceContainerHighest : foco,
                          shape: BoxShape.circle,
                        ),
                        child: cargando
                            ? SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 3, color: sobreFoco),
                              )
                            : Icon(icono, color: apagado ? c.onSurfaceVariant : sobreFoco, size: 23),
                      ),
                    ],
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
