import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/fachada_theme.dart';
import '../../../core/utilidades/csv.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/fachada.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/primary_button.dart';
import '../../ia/data/servicio_ia.dart';
import '../../ia/domain/ia.dart';
import '../../ia/presentation/vidrin_avatar.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../domain/reportes.dart';
import 'grafica_meses.dart';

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
    final nombre =
        'cotizaciones_${_periodo.name}_${ahora.year}${ahora.month.toString().padLeft(2, '0')}'
        '${ahora.day.toString().padLeft(2, '0')}.csv';
    SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(Csv.bytes(Reporte.encabezadosCsv, filas), name: nombre, mimeType: 'text/csv')],
        subject: 'Cotizaciones (${_periodo.etiqueta})',
      ),
    );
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
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5)),
                      SizedBox(width: 12),
                      Text('Vidrín está revisando tus números'),
                    ],
                  ),
                );
              }
              final texto = s.hasError ? ErroresIA.mensaje(s.error!) : (s.data ?? '');
              return ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
                children: [
                  Row(
                    children: [
                      const VidrinAvatar(tamano: 48, flotar: false),
                      const SizedBox(width: 12),
                      Text('Análisis de Vidrín', style: t.headlineMedium),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SelectableText(texto, style: t.bodyLarge),
                  const SizedBox(height: 12),
                  if (!s.hasError)
                    TextButton.icon(
                      onPressed: () => SharePlus.instance.share(ShareParams(text: texto)),
                      icon: const Icon(Icons.share_rounded),
                      label: const Text('Compartir'),
                    ),
                  Text('Sugerencias generadas por IA; decide con tu experiencia.', style: t.bodySmall),
                ],
              );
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

    return Scaffold(
      appBar: AppBar(title: const Text('Reportes')),
      body: FondoApp(
        child: todos == null
            ? const ListaEsqueleto()
            : Builder(
                builder: (context) {
                  final r = Reporte.calcular(todos, _periodo, DateTime.now());
                  final motivos = r.motivosRechazo.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 900),
                      child: ListView(
                        padding: Espacios.lista(context, const EdgeInsets.only(bottom: 24)),
                        children: [
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Row(
                              children: [
                                for (final p in PeriodoReporte.values)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text(p.etiqueta),
                                      selected: _periodo == p,
                                      onSelected: (_) => setState(() => _periodo = p),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text('Aprobado', style: t.titleMedium?.copyWith(color: c.onSurfaceVariant)),
                                const SizedBox(height: 6),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    Dinero.formatear(r.aprobadoCentavos),
                                    style: AppTheme.rotulo(66).copyWith(color: c.onSurface),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                // De cada diez que se deciden, cuántas dicen que sí.
                                HileraVentanas(valor: r.tasaAprobacion, alto: 30, ventanas: 10),
                                const SizedBox(height: 10),
                                Text(
                                  'Te aprueban ${(r.tasaAprobacion * 100).toStringAsFixed(0)} de cada 100',
                                  style: t.titleSmall,
                                ),
                                const SizedBox(height: 18),
                                Row(
                                  children: [
                                    _Dato('${r.cotizaciones}', 'Cotizadas'),
                                    _Dato('${r.aprobadas}', 'Aprobadas'),
                                    _Dato(Dinero.formatear(r.ticketPromedio), 'Ticket promedio', peso: 2),
                                  ],
                                ),
                                const SizedBox(height: 36),
                                Seccion(titulo: 'Cotizado y aprobado', child: GraficaMeses(r.porMes)),
                                const SizedBox(height: 36),
                                _Tabla(
                                  titulo: 'Vidrios más vendidos',
                                  vacio: 'Sin cotizaciones aprobadas en el periodo.',
                                  filas: [
                                    for (final f in r.porMaterial.take(8))
                                      (f.nombre, '${f.m2.toStringAsFixed(1)} m²', Dinero.formatear(f.centavos), f.m2),
                                  ],
                                ),
                                const SizedBox(height: 36),
                                _Tabla(
                                  titulo: 'Por empleado',
                                  vacio: 'Sin cotizaciones en el periodo.',
                                  filas: [
                                    for (final f in r.porEmpleado)
                                      (
                                        f.nombre,
                                        '${f.aprobadas} de ${f.cantidad} aprobadas',
                                        Dinero.formatear(f.centavos),
                                        f.centavos.toDouble(),
                                      ),
                                  ],
                                ),
                                if (motivos.isNotEmpty) ...[
                                  const SizedBox(height: 36),
                                  _Tabla(
                                    titulo: 'Motivos de rechazo',
                                    vacio: '',
                                    filas: [for (final e in motivos) (e.key, '', '${e.value}', e.value.toDouble())],
                                  ),
                                ],
                                const SizedBox(height: 36),
                                PrimaryButton(
                                  key: const Key('reportes_csv'),
                                  texto: 'Exportar a Excel (CSV)',
                                  icono: Icons.table_view_rounded,
                                  onPressed: () => _exportar(todos),
                                ),
                                const SizedBox(height: 12),
                                SecondaryButton(
                                  key: const Key('reportes_ia'),
                                  texto: 'Analizar con Vidrín',
                                  icono: Icons.auto_awesome_rounded,
                                  onPressed: r.cotizaciones == 0
                                      ? null
                                      : () => _analizar(r.resumenTexto(_periodo.etiqueta)),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  'No incluye borradores ni cotizaciones canceladas.',
                                  style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato(this.valor, this.etiqueta, {this.peso = 1});
  final String valor;
  final String etiqueta;
  final int peso;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Expanded(
      flex: peso,
      child: Padding(
        padding: const EdgeInsets.only(right: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(valor, style: t.headlineMedium),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                etiqueta,
                maxLines: 1,
                style: t.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lista ordenada con una tira que muestra cuánto pesa cada renglón frente
/// al primero.
class _Tabla extends StatelessWidget {
  const _Tabla({required this.titulo, required this.filas, required this.vacio});
  final String titulo;
  final List<(String nombre, String detalle, String valor, double peso)> filas;
  final String vacio;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final mayor = filas.fold<double>(0, (m, f) => f.$4 > m ? f.$4 : m);
    return Seccion(
      titulo: titulo,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (filas.isEmpty) Text(vacio, style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant)),
          for (final f in filas)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(child: Text(f.$1, style: t.titleSmall)),
                      const SizedBox(width: 12),
                      Text(f.$3, style: t.titleLarge),
                    ],
                  ),
                  const SizedBox(height: 6),
                  LayoutBuilder(
                    builder: (_, caja) => Container(
                      height: 10,
                      width: caja.maxWidth * (mayor <= 0 ? 0.02 : (f.$4 / mayor).clamp(0.02, 1.0)),
                      decoration: BoxDecoration(
                        color: FachadaTheme.serie(context),
                        borderRadius: const BorderRadius.horizontal(right: Radius.circular(4)),
                      ),
                    ),
                  ),
                  if (f.$2.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(f.$2, style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
