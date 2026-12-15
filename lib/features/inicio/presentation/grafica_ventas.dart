import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utilidades/dinero.dart';

/// Gráfica de barras de ventas por mes (fl_chart). Todos los colores salen
/// del tema; fl_chart no lee el tema por sí solo, por eso se le pasan.
class GraficaVentas extends StatelessWidget {
  const GraficaVentas({super.key, required this.serie});

  final List<({String etiqueta, int centavos})> serie;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final maximo = serie.fold<int>(0, (m, e) => e.centavos > m ? e.centavos : m);
    if (maximo == 0) {
      return Center(
        child: Text('Aún no hay ventas registradas en estos meses.',
            textAlign: TextAlign.center,
            style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant)),
      );
    }
    final tope = maximo * 1.2 / 100;
    return Semantics(
      label: 'Gráfica de ventas: ${[
        for (final e in serie) '${e.etiqueta} ${Dinero.formatear(e.centavos)}'
      ].join(', ')}',
      child: BarChart(
        BarChartData(
          maxY: tope,
          alignment: BarChartAlignment.spaceAround,
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: tope / 4,
            getDrawingHorizontalLine: (_) => FlLine(
                color: c.outlineVariant.withValues(alpha: 0.5),
                strokeWidth: 1,
                dashArray: const [4, 4]),
          ),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (valor, meta) {
                  final i = valor.toInt();
                  if (i < 0 || i >= serie.length) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(serie[i].etiqueta,
                        style: t.labelSmall?.copyWith(color: c.onSurfaceVariant)),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => c.inverseSurface,
              getTooltipItem: (grupo, _, barra, _) => BarTooltipItem(
                Dinero.formatear((barra.toY * 100).round()),
                TextStyle(color: c.onInverseSurface, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < serie.length; i++)
              BarChartGroupData(x: i, barRods: [
                BarChartRodData(
                  toY: serie[i].centavos / 100,
                  width: 18,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: i == serie.length - 1
                        ? [c.primary, c.tertiary]
                        : [c.primary.withValues(alpha: 0.45), c.primary.withValues(alpha: 0.7)],
                  ),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: tope,
                    color: c.surfaceContainerHighest.withValues(alpha: 0.4),
                  ),
                ),
              ]),
          ],
        ),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
      ),
    );
  }
}
