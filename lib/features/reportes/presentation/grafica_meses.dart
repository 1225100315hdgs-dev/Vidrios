import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/showroom.dart';
import '../../../core/utilidades/dinero.dart';
import '../domain/reportes.dart';

/// Cotizado y aprobado por mes. La altura de cada barra es lo que se cotizó y
/// la parte de color, desde abajo, lo que se aprobó. Una sola escala; al tocar
/// un mes se leen sus dos cantidades arriba.
class GraficaMeses extends StatefulWidget {
  const GraficaMeses(this.meses, {super.key});

  final List<(String mes, int cotizado, int aprobado)> meses;

  @override
  State<GraficaMeses> createState() => _GraficaMesesState();
}

class _GraficaMesesState extends State<GraficaMeses> {
  int? _elegido;

  @override
  void didUpdateWidget(GraficaMeses old) {
    super.didUpdateWidget(old);
    if (old.meses.length != widget.meses.length) _elegido = null;
  }

  @override
  Widget build(BuildContext context) {
    final meses = widget.meses;
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    final maximo = meses.fold<int>(0, (m, e) => math.max(m, e.$2));
    if (maximo == 0) {
      return Text('Sin datos en el periodo.', style: t.bodyMedium?.copyWith(color: k.tenue));
    }
    // Arranca en el último mes con movimiento.
    final ultimo = meses.lastIndexWhere((m) => m.$2 > 0);
    final i = (_elegido ?? ultimo).clamp(0, meses.length - 1);

    Widget cantidad(Color color, String etiqueta, int centavos) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3.5)),
              ),
              const SizedBox(width: 7),
              Text(etiqueta, style: t.bodySmall?.copyWith(color: k.tenue)),
            ],
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(Dinero.formatear(centavos), style: t.titleLarge),
          ),
        ],
      ),
    );

    return Semantics(
      label:
          'Gráfica por mes: ${[for (final m in meses) '${Reporte.etiquetaMes(m.$1)} cotizado ${Dinero.formatear(m.$2)}, aprobado ${Dinero.formatear(m.$3)}'].join('; ')}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(Reporte.etiquetaMes(meses[i].$1), style: t.titleSmall),
          const SizedBox(height: 8),
          Row(
            children: [
              cantidad(k.contexto, 'Cotizado', meses[i].$2),
              const SizedBox(width: 16),
              cantidad(k.vidrio, 'Aprobado', meses[i].$3),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 180,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (j, m) in meses.indexed)
                  Expanded(
                    child: GestureDetector(
                      key: Key('reporte_mes_$j'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _elegido = j),
                      child: Column(
                        children: [
                          Expanded(
                            child: _Barra(cotizado: m.$2 / maximo, aprobado: m.$3 / maximo, elegida: j == i),
                          ),
                          const SizedBox(height: 8),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              // Con muchos meses basta el nombre corto.
                              meses.length > 6 ? Reporte.etiquetaMes(m.$1).split(' ').first : Reporte.etiquetaMes(m.$1),
                              style: t.labelMedium?.copyWith(
                                color: j == i ? k.tinta : k.tenue,
                                fontWeight: j == i ? FontWeight.w600 : FontWeight.w500,
                              ),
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

/// La barra de un mes: lo cotizado al fondo y, encima, lo aprobado.
class _Barra extends StatelessWidget {
  const _Barra({required this.cotizado, required this.aprobado, required this.elegida});

  /// De 0 a 1, los dos en la misma escala.
  final double cotizado;
  final double aprobado;
  final bool elegida;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    return LayoutBuilder(
      builder: (context, caja) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (_, v, _) => AnimatedOpacity(
          duration: const Duration(milliseconds: 180),
          opacity: elegida ? 1 : 0.62,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
              child: Container(
                width: math.min(26, caja.maxWidth * 0.66),
                height: math.max(3, caja.maxHeight * cotizado * v),
                color: k.contexto,
                alignment: Alignment.bottomCenter,
                child: aprobado <= 0
                    ? null
                    : Container(
                        height: math.max(3, caja.maxHeight * aprobado * v),
                        // Una línea del color de la hoja separa las dos partes.
                        decoration: BoxDecoration(
                          color: k.vidrio,
                          border: aprobado < cotizado - 0.01 ? Border(top: BorderSide(color: k.hoja, width: 2)) : null,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
