import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/fachada.dart';
import '../domain/presupuesto.dart';

/// Recorrido de la cotización en 3 ventanas (Creada, Enviada, Aprobada) que
/// se van encendiendo. Si se rechazó, se canceló o venció, la última se
/// cierra en rojo con ese estado.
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
    final etiquetas = ['Creada', 'Enviada', malo && estado != EstadoPresupuesto.vencido ? estado.etiqueta : 'Aprobada'];
    if (estado == EstadoPresupuesto.vencido) etiquetas[1] = 'Vencida';
    final iconos = [
      Icons.edit_rounded,
      estado == EstadoPresupuesto.vencido ? Icons.timer_off_rounded : Icons.send_rounded,
      malo && estado != EstadoPresupuesto.vencido ? Icons.close_rounded : Icons.check_rounded,
    ];

    Widget ventana(int i) {
      final hecho = i <= actual;
      final rojo = malo && i == actual;
      return VentanaMarca(
        tam: 46,
        encendida: hecho,
        marco: rojo ? c.error : (hecho ? c.onSurface : c.outlineVariant),
        fondo: rojo ? c.error : (hecho ? null : c.surface),
        child: Icon(iconos[i], size: 22, color: rojo ? c.onError : (hecho ? null : c.outline)),
      );
    }

    Widget linea(int i) => Expanded(
      child: ColoredBox(color: i < actual ? c.onSurface : c.outlineVariant, child: const SizedBox(height: 4)),
    );

    return Semantics(
      label: 'Recorrido: ${etiquetas[actual]}',
      child: Column(
        children: [
          Row(children: [ventana(0), linea(0), ventana(1), linea(1), ventana(2)]),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < 3; i++)
                Expanded(
                  child: Text(
                    etiquetas[i],
                    key: Key('recorrido_$i'),
                    textAlign: i == 0 ? TextAlign.left : (i == 1 ? TextAlign.center : TextAlign.right),
                    style: t.labelLarge?.copyWith(
                      fontWeight: i == actual ? FontWeight.w800 : FontWeight.w500,
                      color: malo && i == actual ? c.error : (i <= actual ? c.onSurface : c.onSurfaceVariant),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
