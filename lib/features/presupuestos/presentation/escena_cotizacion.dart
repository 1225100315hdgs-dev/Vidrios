import 'package:material_ui/material_ui.dart';

import '../../../core/theme/showroom.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/avance.dart';
import '../../../core/widgets/importe.dart';
import '../../../core/widgets/pieza.dart';
import '../domain/presupuesto.dart';
import 'tarjeta_cotizacion.dart';

/// Lo primero de una cotización: sus piezas a escala paradas en la sala, con
/// sus medidas; debajo, de quién es, el total y en qué va. Llega hasta arriba,
/// detrás de la barra de título.
class EscenaCotizacion extends StatelessWidget {
  const EscenaCotizacion(this.p, {super.key, this.titulo, this.tono, this.etiqueta});

  final Presupuesto p;

  /// Texto sobre el total; si no se da, el nombre del cliente.
  final String? titulo;

  /// Estado propio (por ejemplo, la etapa del trabajo). Si no se dan, los de
  /// la cotización.
  final Tono? tono;
  final String? etiqueta;

  static const int _maximo = 6;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    final estado = p.estadoEfectivo();
    final tono = this.tono ?? PiezasCotizacion.tono(estado, k);
    final piezas = p.elementos.fold<int>(0, (s, e) => s + e.cantidad);
    final m2 = p.elementos.fold<double>(0, (s, e) => s + e.anchoCm * e.altoCm / 10000 * e.cantidad);
    final nombre = titulo ?? (p.clienteNombre.trim().isEmpty ? 'Sin nombre' : p.clienteNombre);
    var vanos = PiezasCotizacion.vanos(p.elementos, p.tipoTrabajo, maximo: _maximo);
    if (vanos.isEmpty) vanos = [PiezasCotizacion.tipica(p.tipoTrabajo)];
    final arriba = MediaQuery.paddingOf(context).top;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: arriba + (vanos.length > 2 ? 330 : 292),
          padding: EdgeInsets.only(top: arriba),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [k.pagina, k.fondoAlto, k.pagina],
              stops: const [0, 0.55, 1],
            ),
          ),
          child: Hero(
            tag: 'pieza_${p.id}',
            child: Material(
              type: MaterialType.transparency,
              child: EscenaPiezas(vanos: vanos, luz: tono.canto, medidas: p.elementos.isNotEmpty),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(nombre, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.headlineSmall),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Importe(p.totalCentavos, estilo: t.displayMedium),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 11),
                    child: EtiquetaEstado(
                      etiqueta ?? estado.etiqueta,
                      color: tono.canto,
                      estilo: t.titleSmall?.copyWith(fontSize: 15, height: 1.2),
                    ),
                  ),
                ],
              ),
              Text(
                '${p.tipoTrabajo.etiqueta}, ${piezas == 1 ? '1 pieza' : '$piezas piezas'}, ${Numero.area(m2)}'
                '${piezas > _maximo ? ' (se ven $_maximo)' : ''}',
                style: t.bodyMedium?.copyWith(color: k.tenue),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
