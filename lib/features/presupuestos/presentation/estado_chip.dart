import 'package:material_ui/material_ui.dart';

import '../../../core/theme/fachada_theme.dart';
import '../domain/presupuesto.dart';

/// Etiqueta del estado de la cotización. Lleva ícono y texto para no
/// depender solo del color (accesibilidad).
class EstadoChip extends StatelessWidget {
  const EstadoChip(this.estado, {super.key});

  final EstadoPresupuesto estado;

  static Tono tono(EstadoPresupuesto e, FachadaTheme k) => switch (e) {
    EstadoPresupuesto.borrador => k.neutro,
    EstadoPresupuesto.pendiente => k.advertencia,
    EstadoPresupuesto.enviado => k.info,
    // Aprobada = luz encendida, como sus ventanas.
    EstadoPresupuesto.aceptado => Tono(k.luz, k.sobreLuz),
    EstadoPresupuesto.rechazado => k.peligro,
    EstadoPresupuesto.cancelado => k.neutro,
    EstadoPresupuesto.vencido => k.advertencia,
  };

  static IconData icono(EstadoPresupuesto e) => switch (e) {
    EstadoPresupuesto.borrador => Icons.edit_rounded,
    EstadoPresupuesto.pendiente => Icons.hourglass_top_rounded,
    EstadoPresupuesto.enviado => Icons.send_rounded,
    EstadoPresupuesto.aceptado => Icons.check_rounded,
    EstadoPresupuesto.rechazado => Icons.close_rounded,
    EstadoPresupuesto.cancelado => Icons.block_rounded,
    EstadoPresupuesto.vencido => Icons.event_busy_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final t = tono(estado, FachadaTheme.of(context));
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.fromLTRB(9, 6, 12, 6),
      decoration: ShapeDecoration(color: t.fondo, shape: const StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono(estado), size: 15, color: t.contenido),
          const SizedBox(width: 5),
          Text(
            estado.etiqueta,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: t.contenido, fontWeight: FontWeight.w700, height: 1.15),
          ),
        ],
      ),
    );
  }
}
