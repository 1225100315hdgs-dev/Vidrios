import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/prisma.dart';
import '../domain/presupuesto.dart';

/// Recorrido de la cotización en 3 pasos (Creada → Enviada → Aprobada), con
/// el paso actual resaltado con el degradado del prisma. Si se rechazó, se
/// canceló o venció, el último paso se pinta en rojo con ese estado.
class RecorridoCotizacion extends StatelessWidget {
  const RecorridoCotizacion({super.key, required this.estado});

  final EstadoPresupuesto estado;

  /// Índice del paso alcanzado (0, 1 o 2).
  static int paso(EstadoPresupuesto e) => switch (e) {
        EstadoPresupuesto.borrador || EstadoPresupuesto.pendiente => 0,
        EstadoPresupuesto.enviado || EstadoPresupuesto.vencido => 1,
        EstadoPresupuesto.aceptado || EstadoPresupuesto.rechazado || EstadoPresupuesto.cancelado => 2,
      };

  static bool esFinMalo(EstadoPresupuesto e) =>
      e == EstadoPresupuesto.rechazado || e == EstadoPresupuesto.cancelado || e == EstadoPresupuesto.vencido;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final actual = paso(estado);
    final malo = esFinMalo(estado);
    final etiquetas = [
      'Creada',
      'Enviada',
      malo && estado != EstadoPresupuesto.vencido ? estado.etiqueta : 'Aprobada',
    ];
    if (estado == EstadoPresupuesto.vencido) etiquetas[1] = 'Vencida';
    final iconos = [
      Icons.edit_note_rounded,
      estado == EstadoPresupuesto.vencido ? Icons.timer_off_rounded : Icons.send_rounded,
      malo && estado != EstadoPresupuesto.vencido ? Icons.close_rounded : Icons.verified_rounded,
    ];

    Widget punto(int i) {
      final hecho = i <= actual;
      final rojo = malo && i == actual;
      return AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: hecho && !rojo ? degradadoPrisma(inicio: Alignment.topLeft, fin: Alignment.bottomRight) : null,
          color: rojo ? c.error : (hecho ? null : c.surfaceContainerHighest),
          boxShadow: i == actual
              ? [BoxShadow(color: (rojo ? c.error : prismaColores.first).withValues(alpha: 0.35), blurRadius: 12)]
              : null,
        ),
        child: Icon(iconos[i], size: 18, color: hecho ? Colors.white : c.onSurfaceVariant),
      );
    }

    Widget linea(int i) => Expanded(
          child: Container(
            height: 3,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              gradient: i < actual ? degradadoPrisma() : null,
              color: i < actual ? null : c.surfaceContainerHighest,
            ),
          ),
        );

    return Semantics(
      label: 'Recorrido: ${etiquetas[actual]}',
      child: Column(children: [
        Row(children: [punto(0), linea(0), punto(1), linea(1), punto(2)]),
        const SizedBox(height: 6),
        Row(children: [
          for (var i = 0; i < 3; i++)
            Expanded(
              child: Text(
                etiquetas[i],
                key: Key('recorrido_$i'),
                textAlign: i == 0 ? TextAlign.left : (i == 1 ? TextAlign.center : TextAlign.right),
                style: t.labelMedium?.copyWith(
                  fontWeight: i == actual ? FontWeight.w800 : FontWeight.w500,
                  color: malo && i == actual ? c.error : (i <= actual ? c.onSurface : c.onSurfaceVariant),
                ),
              ),
            ),
        ]),
      ]),
    );
  }
}
