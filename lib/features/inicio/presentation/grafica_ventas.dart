import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/showroom.dart';
import '../../../core/utilidades/dinero.dart';

/// Ventas de los últimos meses en barras: la altura es lo vendido. La elegida
/// (al principio, la del mes) toma el color del vidrio y su cantidad se lee
/// arriba.
class GraficaVentas extends StatefulWidget {
  const GraficaVentas({super.key, required this.serie});

  final List<({String etiqueta, int centavos})> serie;

  @override
  State<GraficaVentas> createState() => _GraficaVentasState();
}

class _GraficaVentasState extends State<GraficaVentas> {
  int? _elegido;

  @override
  Widget build(BuildContext context) {
    final serie = widget.serie;
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    final maximo = serie.fold<int>(0, (m, e) => math.max(m, e.centavos));
    if (maximo == 0) {
      return Align(
        alignment: Alignment.topLeft,
        child: Text('Aún no hay ventas registradas en estos meses.', style: t.bodyMedium?.copyWith(color: k.tenue)),
      );
    }
    final i = (_elegido ?? serie.length - 1).clamp(0, serie.length - 1);
    return Semantics(
      label:
          'Gráfica de ventas: ${[for (final e in serie) '${e.etiqueta} ${Dinero.formatear(e.centavos)}'].join(', ')}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ventas de ${serie[i].etiqueta.toLowerCase()}', style: t.bodySmall?.copyWith(color: k.tenue)),
          Text(Dinero.formatear(serie[i].centavos), style: t.headlineMedium),
          const SizedBox(height: 16),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = 0; j < serie.length; j++)
                  Expanded(
                    child: GestureDetector(
                      key: Key('venta_mes_$j'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _elegido = j),
                      child: Column(
                        children: [
                          Expanded(
                            child: BarraMes(parte: serie[j].centavos / maximo, elegida: j == i),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            serie[j].etiqueta,
                            maxLines: 1,
                            style: t.labelMedium?.copyWith(
                              color: j == i ? k.tinta : k.tenue,
                              fontWeight: j == i ? FontWeight.w600 : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Una barra de la gráfica, delgada y parada en el piso. En cero queda una
/// línea, para que el mes no desaparezca.
class BarraMes extends StatelessWidget {
  const BarraMes({super.key, required this.parte, required this.elegida, this.ancho = 22});

  /// De 0 a 1.
  final double parte;
  final bool elegida;
  final double ancho;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final color = elegida ? k.vidrio : k.contexto;
    return LayoutBuilder(
      builder: (context, caja) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: parte.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (_, v, _) => Align(
          alignment: Alignment.bottomCenter,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: math.min(ancho, caja.maxWidth * 0.62),
            height: math.max(3, caja.maxHeight * v),
            decoration: BoxDecoration(
              color: color,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
              boxShadow: k.noche && elegida
                  ? [BoxShadow(color: k.vidrio.withValues(alpha: 0.45), blurRadius: 14)]
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
