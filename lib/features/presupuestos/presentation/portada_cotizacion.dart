import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/bloque.dart';
import '../../../core/widgets/fachada.dart';
import '../domain/presupuesto.dart';
import 'casa_cotizacion.dart';

/// La casa de la cotización en grande, de lado a lado: el cliente, sus
/// ventanas a escala y, en el guardapolvo, el total y el estado. Va justo
/// debajo de una `BarraMuro` con la misma pintura.
class PortadaCotizacion extends StatelessWidget {
  const PortadaCotizacion(this.p, {super.key, this.titulo, this.pintura, this.luz, this.etiqueta, this.pie});

  final Presupuesto p;

  /// Texto grande; si no se da, el nombre del cliente.
  final String? titulo;

  /// Pintura propia; si no se da, la del cliente.
  final Pintura? pintura;

  /// Luz y texto propios (por ejemplo, la etapa del trabajo). Si no se dan,
  /// los del estado de la cotización.
  final LuzVentana? luz;
  final String? etiqueta;

  /// Botones dentro del guardapolvo.
  final Widget? pie;

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    final t = Theme.of(context).textTheme;
    final pintura = this.pintura ?? CasaCotizacion.pintura(p);
    final muro = pintura.muro(b), tinta = pintura.tinta(b);
    final zoclo = pintura.zoclo(b), tintaZoclo = pintura.tintaZoclo(b);
    final estado = p.estadoEfectivo();
    final encendido = luz ?? CasaCotizacion.luz(estado);
    final piezas = p.elementos.fold<int>(0, (s, e) => s + e.cantidad);
    final m2 = p.elementos.fold<double>(0, (s, e) => s + e.anchoCm * e.altoCm / 10000 * e.cantidad);
    final nombre = titulo ?? (p.clienteNombre.trim().isEmpty ? 'Sin nombre' : p.clienteNombre);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColoredBox(
          color: muro,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nombre,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.displaySmall?.copyWith(color: tinta),
                ),
                const SizedBox(height: 6),
                Text(
                  '${p.tipoTrabajo.etiqueta}, ${piezas == 1 ? '1 pieza' : '$piezas piezas'}, ${Numero.area(m2)}',
                  style: t.titleSmall?.copyWith(color: tinta, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 172,
                  width: double.infinity,
                  child: Hero(
                    tag: 'casa_${p.id}',
                    child: Ventanas(
                      vanos: CasaCotizacion.vanos(p.elementos, p.tipoTrabajo, maximo: 12),
                      estado: encendido,
                      marco: tinta,
                      separacion: 11,
                      grosor: 5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        ColoredBox(
          color: zoclo,
          child: SobreMuro(
            fondo: zoclo,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            Dinero.formatear(p.totalCentavos),
                            style: t.displaySmall?.copyWith(color: tintaZoclo),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      PuntoLuz(estado: encendido, marco: tintaZoclo, tam: 19),
                      const SizedBox(width: 9),
                      Text(etiqueta ?? estado.etiqueta, style: t.titleLarge?.copyWith(color: tintaZoclo)),
                    ],
                  ),
                  if (pie != null) ...[const SizedBox(height: 14), pie!],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
