import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/cristal_theme.dart';
import '../../../core/utilidades/csv.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/moderno.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../ia/data/servicio_ia.dart';
import '../../ia/domain/ia.dart';
import '../../ia/presentation/vidrin_avatar.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../domain/reportes.dart';

/// Reportes del negocio (solo administrador): cotizado contra aprobado por
/// mes, tasa de aprobación, ticket promedio, vidrios más vendidos,
/// desempeño por empleado y motivos de rechazo. Se exporta a CSV (Excel).
class ReportesPantalla extends ConsumerStatefulWidget {
  const ReportesPantalla({super.key});

  @override
  ConsumerState<ReportesPantalla> createState() => _ReportesState();
}

class _ReportesState extends ConsumerState<ReportesPantalla> {
  PeriodoReporte _periodo = PeriodoReporte.tresMeses;

  void _exportar(List<Presupuesto> todos) {
    final ahora = DateTime.now();
    final filas = Reporte.filasCsv(todos, _periodo, ahora);
    final nombre = 'cotizaciones_${_periodo.name}_${ahora.year}${ahora.month.toString().padLeft(2, '0')}'
        '${ahora.day.toString().padLeft(2, '0')}.csv';
    SharePlus.instance.share(ShareParams(
      files: [XFile.fromData(Csv.bytes(Reporte.encabezadosCsv, filas), name: nombre, mimeType: 'text/csv')],
      subject: 'Cotizaciones (${_periodo.etiqueta})',
    ));
  }

  /// La IA revisa los números (sin datos de clientes) y sugiere acciones.
  void _analizar(String resumen) {
    final futuro = ref.read(servicioIAProvider).texto(PromptsIA.analizarReporte(resumen), temperatura: 0.4);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.8),
          child: FutureBuilder<String>(
            future: futuro,
            builder: (ctx, s) {
              final t = Theme.of(ctx).textTheme;
              if (s.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.all(32),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5)),
                    SizedBox(width: 12),
                    Text('Vidrín está revisando tus números…'),
                  ]),
                );
              }
              final texto = s.hasError ? ErroresIA.mensaje(s.error!) : (s.data ?? '');
              return ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: [
                Row(children: [
                  const VidrinAvatar(tamano: 40, flotar: false),
                  const SizedBox(width: 8),
                  Text('Análisis de Vidrín', style: t.titleLarge),
                ]),
                const SizedBox(height: 12),
                SelectableText(texto, style: t.bodyLarge),
                const SizedBox(height: 12),
                if (!s.hasError)
                  TextButton.icon(
                    onPressed: () => SharePlus.instance.share(ShareParams(text: texto)),
                    icon: const Icon(Icons.share_rounded),
                    label: const Text('Compartir'),
                  ),
                Text('Sugerencias generadas por IA; decide con tu experiencia.',
                    style: t.bodySmall),
              ]);
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final todos = ref.watch(presupuestosProvider).value;
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final k = CristalTheme.of(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Reportes')),
      body: FondoCristal(
        child: SafeArea(
          child: todos == null
              ? const ListaEsqueleto()
              : Builder(builder: (context) {
                  final r = Reporte.calcular(todos, _periodo, DateTime.now());
                  Widget dato(String titulo, String valor, {Color? color}) => GlassCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(valor, style: t.titleLarge?.copyWith(color: color)),
                          Text(titulo, style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
                        ]),
                      );
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 900),
                      child: ListView(padding: const EdgeInsets.all(16), children: [
                        EncabezadoHero(
                          icono: Icons.insights_rounded,
                          titulo: Dinero.formatear(r.aprobadoCentavos),
                          subtitulo: 'Aprobado · ${_periodo.etiqueta.toLowerCase()}',
                          datos: [
                            DatoHero('${r.cotizaciones}', 'Cotizaciones', icono: Icons.request_quote_rounded),
                            DatoHero('${(r.tasaAprobacion * 100).toStringAsFixed(0)} %', 'Aprobación',
                                icono: Icons.thumb_up_alt_rounded),
                            DatoHero(Dinero.formatear(r.ticketPromedio), 'Ticket promedio', icono: Icons.sell_rounded),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(children: [
                            for (final p in PeriodoReporte.values)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(p.etiqueta),
                                  selected: _periodo == p,
                                  onSelected: (_) => setState(() => _periodo = p),
                                ),
                              ),
                          ]),
                        ),
                        const SizedBox(height: 12),
                        GridView.count(
                          crossAxisCount: MediaQuery.sizeOf(context).width >= 700 ? 4 : 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 1.9,
                          children: [
                            dato('Cotizaciones', '${r.cotizaciones}'),
                            dato('Aprobado', Dinero.formatear(r.aprobadoCentavos),
                                color: k.exito.contenido),
                            dato('Tasa de aprobación',
                                '${(r.tasaAprobacion * 100).toStringAsFixed(0)} %'),
                            dato('Ticket promedio', Dinero.formatear(r.ticketPromedio)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        GlassCard(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('Cotizado y aprobado por mes', style: t.titleMedium),
                            const SizedBox(height: 4),
                            Row(children: [
                              _Leyenda(color: c.primary.withValues(alpha: 0.35), texto: 'Cotizado'),
                              const SizedBox(width: 12),
                              _Leyenda(color: k.accion.first, texto: 'Aprobado'),
                            ]),
                            const SizedBox(height: 12),
                            SizedBox(height: 220, child: _GraficaMeses(r.porMes)),
                          ]),
                        ),
                        const SizedBox(height: 12),
                        _Tabla(
                          titulo: 'Vidrios más vendidos',
                          vacio: 'Sin cotizaciones aprobadas en el periodo.',
                          filas: [
                            for (final f in r.porMaterial.take(8))
                              (f.nombre, '${f.m2.toStringAsFixed(1)} m²', Dinero.formatear(f.centavos)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _Tabla(
                          titulo: 'Por empleado',
                          vacio: 'Sin cotizaciones en el periodo.',
                          filas: [
                            for (final f in r.porEmpleado)
                              (f.nombre, '${f.aprobadas} de ${f.cantidad} aprobadas',
                                  Dinero.formatear(f.centavos)),
                          ],
                        ),
                        if (r.motivosRechazo.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          _Tabla(
                            titulo: 'Motivos de rechazo',
                            vacio: '',
                            filas: [
                              for (final e in (r.motivosRechazo.entries.toList()
                                ..sort((a, b) => b.value.compareTo(a.value))))
                                (e.key, '', '${e.value}'),
                            ],
                          ),
                        ],
                        const SizedBox(height: 16),
                        SecondaryButton(
                          key: const Key('reportes_ia'),
                          texto: 'Analizar con Vidrín',
                          icono: Icons.auto_awesome_rounded,
                          onPressed: r.cotizaciones == 0
                              ? null
                              : () => _analizar(r.resumenTexto(_periodo.etiqueta)),
                        ),
                        const SizedBox(height: 10),
                        PrimaryButton(
                          key: const Key('reportes_csv'),
                          texto: 'Exportar a Excel (CSV)',
                          icono: Icons.table_view_rounded,
                          onPressed: () => _exportar(todos),
                        ),
                        const SizedBox(height: 8),
                        Text('No incluye borradores ni cotizaciones canceladas.',
                            textAlign: TextAlign.center,
                            style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
                      ]),
                    ),
                  );
                }),
        ),
      ),
    );
  }
}

class _Leyenda extends StatelessWidget {
  const _Leyenda({required this.color, required this.texto});
  final Color color;
  final String texto;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Text(texto, style: Theme.of(context).textTheme.labelMedium),
      ]);
}

class _GraficaMeses extends StatelessWidget {
  const _GraficaMeses(this.meses);
  final List<(String, int, int)> meses;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final k = CristalTheme.of(context);
    final t = Theme.of(context).textTheme;
    final maximo = meses.fold<int>(0, (m, e) => e.$2 > m ? e.$2 : m);
    if (maximo == 0) {
      return Center(
        child: Text('Sin datos en el periodo.',
            style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant)),
      );
    }
    final tope = maximo * 1.15 / 100;
    final ancho = meses.length > 6 ? 8.0 : 14.0;
    return Semantics(
      label: 'Gráfica por mes: ${[
        for (final m in meses)
          '${Reporte.etiquetaMes(m.$1)} cotizado ${Dinero.formatear(m.$2)}, aprobado ${Dinero.formatear(m.$3)}'
      ].join('; ')}',
      child: BarChart(
        BarChartData(
          maxY: tope,
          alignment: BarChartAlignment.spaceAround,
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: tope / 4,
            getDrawingHorizontalLine: (_) => FlLine(
                color: c.outlineVariant.withValues(alpha: 0.5), strokeWidth: 1, dashArray: const [4, 4]),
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
                  if (i < 0 || i >= meses.length) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(Reporte.etiquetaMes(meses[i].$1),
                        style: t.labelSmall?.copyWith(color: c.onSurfaceVariant)),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => c.inverseSurface,
              getTooltipItem: (grupo, _, barra, indice) => BarTooltipItem(
                '${indice == 0 ? 'Cotizado' : 'Aprobado'}\n${Dinero.formatear((barra.toY * 100).round())}',
                TextStyle(color: c.onInverseSurface, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < meses.length; i++)
              BarChartGroupData(x: i, barsSpace: 3, barRods: [
                BarChartRodData(
                  toY: meses[i].$2 / 100,
                  width: ancho,
                  color: c.primary.withValues(alpha: 0.35),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                ),
                BarChartRodData(
                  toY: meses[i].$3 / 100,
                  width: ancho,
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: k.accion.reversed.toList(),
                  ),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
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

class _Tabla extends StatelessWidget {
  const _Tabla({required this.titulo, required this.filas, required this.vacio});
  final String titulo;
  final List<(String, String, String)> filas;
  final String vacio;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(titulo, style: t.titleMedium),
        const SizedBox(height: 6),
        if (filas.isEmpty)
          Text(vacio, style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant)),
        for (final f in filas)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              Expanded(child: Text(f.$1, style: t.bodyMedium)),
              if (f.$2.isNotEmpty)
                Text(f.$2, style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
              const SizedBox(width: 12),
              Text(f.$3, style: t.titleSmall),
            ]),
          ),
      ]),
    );
  }
}
