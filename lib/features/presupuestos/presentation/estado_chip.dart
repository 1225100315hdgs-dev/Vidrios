import 'package:material_ui/material_ui.dart';

import '../../../core/theme/cristal_theme.dart';
import '../domain/presupuesto.dart';

/// Chip de color para el estado de la cotización. Lleva ícono y texto para
/// no depender solo del color (accesibilidad). Los colores salen de
/// CristalTheme, así funcionan en claro y oscuro.
class EstadoChip extends StatelessWidget {
  const EstadoChip(this.estado, {super.key});

  final EstadoPresupuesto estado;

  static Tono tono(EstadoPresupuesto e, CristalTheme k) => switch (e) {
    EstadoPresupuesto.borrador => k.neutro,
    EstadoPresupuesto.pendiente => k.advertencia,
    EstadoPresupuesto.enviado => k.info,
    EstadoPresupuesto.aceptado => k.exito,
    EstadoPresupuesto.rechazado => k.peligro,
    EstadoPresupuesto.cancelado => k.neutro,
    EstadoPresupuesto.vencido => k.advertencia,
  };

  static IconData icono(EstadoPresupuesto e) => switch (e) {
    EstadoPresupuesto.borrador => Icons.edit_note_rounded,
    EstadoPresupuesto.pendiente => Icons.hourglass_top_rounded,
    EstadoPresupuesto.enviado => Icons.send_rounded,
    EstadoPresupuesto.aceptado => Icons.check_circle_rounded,
    EstadoPresupuesto.rechazado => Icons.cancel_rounded,
    EstadoPresupuesto.cancelado => Icons.block_rounded,
    EstadoPresupuesto.vencido => Icons.event_busy_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final t = tono(estado, CristalTheme.of(context));
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.fromLTRB(8, 4, 10, 4),
      decoration: BoxDecoration(
        color: t.fondo,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: t.contenido.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono(estado), size: 14, color: t.contenido),
          const SizedBox(width: 4),
          Text(
            estado.etiqueta,
            style: TextStyle(color: t.contenido, fontWeight: FontWeight.w600, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// Degradado oscuro por estado (avatares de las listas). El texto blanco
/// encima tiene contraste ≥ 4.5:1.
List<Color> coloresEstado(EstadoPresupuesto e) => switch (e) {
  EstadoPresupuesto.borrador || EstadoPresupuesto.cancelado => const [Color(0xFF475569), Color(0xFF334155)],
  EstadoPresupuesto.pendiente => const [Color(0xFFB45309), Color(0xFF78350F)],
  EstadoPresupuesto.enviado => const [Color(0xFF0369A1), Color(0xFF075985)],
  EstadoPresupuesto.aceptado => const [Color(0xFF15803D), Color(0xFF14532D)],
  EstadoPresupuesto.rechazado => const [Color(0xFFB91C1C), Color(0xFF7F1D1D)],
  EstadoPresupuesto.vencido => const [Color(0xFFC2410C), Color(0xFF7C2D12)],
};

/// Qué tan avanzada va una cotización (barrita de las listas).
double avanceEstado(EstadoPresupuesto e) => switch (e) {
  EstadoPresupuesto.borrador => 0.15,
  EstadoPresupuesto.pendiente => 0.35,
  EstadoPresupuesto.enviado => 0.6,
  _ => 1,
};
