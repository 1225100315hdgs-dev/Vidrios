import 'package:material_ui/material_ui.dart';

import '../theme/showroom.dart';
import 'animaciones.dart';

/// Botón de la acción más importante de la pantalla: píldora oscura de día y
/// clara de noche.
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

  static const double alto = 56;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final activo = onPressed != null && !cargando;
    final apagado = !activo && !cargando;
    final tinta = apagado ? k.tenue : k.sobreAccion;
    return Semantics(
      button: true,
      enabled: activo,
      child: PressableScale(
        onTap: activo ? onPressed : null,
        child: Material(
          color: apagado ? k.marcado : k.accion,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: activo ? onPressed : null,
            child: SizedBox(
              height: alto,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  mainAxisSize: expandido ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (cargando)
                      Padding(
                        padding: const EdgeInsets.only(right: 11),
                        child: SizedBox(
                          width: 19,
                          height: 19,
                          child: CircularProgressIndicator(strokeWidth: 2.4, color: tinta),
                        ),
                      )
                    else if (icono != null)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Icon(icono, color: tinta, size: 20),
                      ),
                    // En pantallas angostas el texto se achica un poco; nunca
                    // se corta.
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          texto,
                          maxLines: 1,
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
