import 'package:material_ui/material_ui.dart';

import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/avance.dart';
import '../domain/presupuesto.dart';
import 'tarjeta_cotizacion.dart';

/// Estado de la cotización: un punto de su color y su nombre, para no depender
/// solo del color (accesibilidad).
class EstadoChip extends StatelessWidget {
  const EstadoChip(this.estado, {super.key});

  final EstadoPresupuesto estado;

  static IconData icono(EstadoPresupuesto e) => switch (e) {
    EstadoPresupuesto.borrador => Iconos.borrador,
    EstadoPresupuesto.pendiente => Iconos.espera,
    EstadoPresupuesto.enviado => Iconos.enviar,
    EstadoPresupuesto.aceptado => Iconos.correcto,
    EstadoPresupuesto.rechazado => Iconos.cancelar,
    EstadoPresupuesto.cancelado => Iconos.bloquear,
    EstadoPresupuesto.vencido => Iconos.sinVisitas,
  };

  @override
  Widget build(BuildContext context) =>
      EtiquetaEstado(estado.etiqueta, color: PiezasCotizacion.canto(estado, Showroom.of(context)));
}
