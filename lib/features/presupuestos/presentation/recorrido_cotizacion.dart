import 'package:material_ui/material_ui.dart';

import '../../../core/theme/showroom.dart';
import '../../../core/widgets/avance.dart';
import '../../../core/widgets/hoja.dart';
import '../domain/presupuesto.dart';
import 'tarjeta_cotizacion.dart';

/// Recorrido de la cotización en tres pasos (Creada, Enviada, Aprobada), en
/// una hoja cuyo canto se va llenando. Si se rechazó, se canceló o venció, el
/// canto queda en rojo y el último paso lleva ese estado.
class RecorridoCotizacion extends StatelessWidget {
  const RecorridoCotizacion({super.key, required this.estado, this.pie});

  final EstadoPresupuesto estado;

  /// Botones u otra cosa debajo de los pasos.
  final Widget? pie;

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
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    final actual = paso(estado);
    final malo = esFinMalo(estado);
    final etiquetas = ['Creada', 'Enviada', malo && estado != EstadoPresupuesto.vencido ? estado.etiqueta : 'Aprobada'];
    if (estado == EstadoPresupuesto.vencido) etiquetas[1] = 'Vencida';
    final color = malo ? k.peligro.canto : PiezasCotizacion.canto(estado, k);
    return Hoja(
      canto: color,
      avance: malo ? 1 : PiezasCotizacion.avance(estado),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
      child: Semantics(
        label: 'Recorrido: ${etiquetas[actual]}',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(switch (estado) {
              EstadoPresupuesto.borrador => 'Es un borrador: todavía la puedes cambiar',
              EstadoPresupuesto.pendiente => 'Lista, falta mandarla al cliente',
              EstadoPresupuesto.enviado => 'El cliente ya la tiene, falta su respuesta',
              EstadoPresupuesto.aceptado => 'El cliente la aceptó',
              EstadoPresupuesto.rechazado => 'El cliente la rechazó',
              EstadoPresupuesto.cancelado => 'Ya no se va a hacer',
              EstadoPresupuesto.vencido => 'Pasó su vigencia sin respuesta',
            }, style: t.titleSmall?.copyWith(fontSize: 15)),
            const SizedBox(height: 14),
            FilaPasos(
              actual: actual,
              color: color,
              pasos: [for (var i = 0; i < 3; i++) (texto: etiquetas[i], cuando: null, llave: Key('recorrido_$i'))],
            ),
            if (pie != null) ...[const SizedBox(height: 16), pie!],
          ],
        ),
      ),
    );
  }
}
