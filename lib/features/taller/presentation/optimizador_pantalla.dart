import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../domain/optimizador_cortes.dart';
import '../../../core/widgets/moderno.dart';

/// Plan de corte de una cotización: cuántas hojas de vidrio se necesitan y
/// dónde va cada pieza, con el aprovechamiento de cada hoja.
class OptimizadorPantalla extends ConsumerStatefulWidget {
  const OptimizadorPantalla({super.key, required this.presupuestoId});
  final String presupuestoId;

  @override
  ConsumerState<OptimizadorPantalla> createState() => _OptimizadorState();
}

class _OptimizadorState extends ConsumerState<OptimizadorPantalla> {
  TamanoHoja _hoja = TamanoHoja.comunes.first;
  final _ancho = TextEditingController();
  final _alto = TextEditingController();
  bool _personalizada = false;
  double _separacion = 0;
  bool _giro = true;

  @override
  void dispose() {
    _ancho.dispose();
    _alto.dispose();
    super.dispose();
  }

  (double, double) get _medidaHoja {
    if (!_personalizada) return (_hoja.ancho, _hoja.alto);
    final a = double.tryParse(_ancho.text.replaceAll(',', '.')) ?? 0;
    final h = double.tryParse(_alto.text.replaceAll(',', '.')) ?? 0;
    return (a, h);
  }

  @override
  Widget build(BuildContext context) {
    final lista = ref.watch(presupuestosProvider).value ?? const <Presupuesto>[];
    final p = lista.where((x) => x.id == widget.presupuestoId).firstOrNull;
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final (hw, hh) = _medidaHoja;
    final valida = hw >= 20 && hh >= 20;
    final planes = p == null || !valida
        ? const <PlanCorte>[]
        : OptimizadorCortes.desdePresupuesto(p,
            hojaAncho: hw, hojaAlto: hh, separacionCm: _separacion, permitirGiro: _giro);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: Text(p == null ? 'Optimizar cortes' : 'Cortes ${p.folio}')),
      body: FondoCristal(
        child: SafeArea(
          child: p == null
              ? const ListaEsqueleto()
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 900),
                    child: ListView(padding: Espacios.lista(context, const EdgeInsets.all(16)), children: [
                      EncabezadoHero(
                        icono: Icons.content_cut_rounded,
                        titulo: p == null ? 'Optimizar cortes' : 'Cortes ${p.folio}',
                        subtitulo: 'Acomoda las piezas en las hojas para desperdiciar menos vidrio.',
                      ),
                      const SizedBox(height: 16),
                      GlassCard(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Text('Tamaño de la hoja (cm)', style: t.titleMedium),
                          const SizedBox(height: 8),
                          Wrap(spacing: 8, runSpacing: 8, children: [
                            for (final h in TamanoHoja.comunes)
                              ChoiceChip(
                                label: Text(h.nombre),
                                selected: !_personalizada && _hoja == h,
                                onSelected: (_) => setState(() {
                                  _hoja = h;
                                  _personalizada = false;
                                }),
                              ),
                            ChoiceChip(
                              label: const Text('Otra'),
                              selected: _personalizada,
                              onSelected: (_) => setState(() => _personalizada = true),
                            ),
                          ]),
                          if (_personalizada) ...[
                            const SizedBox(height: 8),
                            Row(children: [
                              Expanded(
                                child: TextField(
                                  controller: _ancho,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  decoration: const InputDecoration(labelText: 'Ancho'),
                                  onChanged: (_) => setState(() {}),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: _alto,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  decoration: const InputDecoration(labelText: 'Alto'),
                                  onChanged: (_) => setState(() {}),
                                ),
                              ),
                            ]),
                          ],
                          const SizedBox(height: 8),
                          Row(children: [
                            Expanded(
                              child: Text('Separación entre cortes: '
                                  '${_separacion == 0 ? 'ninguna (rayado)' : '${_separacion.toStringAsFixed(1)} cm'}'),
                            ),
                          ]),
                          Slider(
                            value: _separacion,
                            max: 1,
                            divisions: 10,
                            onChanged: (v) => setState(() => _separacion = v),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Permitir girar piezas'),
                            subtitle: const Text('Apágalo si el vidrio tiene veta o dibujo'),
                            value: _giro,
                            onChanged: (v) => setState(() => _giro = v),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 12),
                      if (!valida)
                        const GlassCard(child: Text('Escribe un tamaño de hoja válido (mínimo 20 × 20 cm).'))
                      else
                        for (final plan in planes) _Plan(plan: plan),
                      const SizedBox(height: 12),
                      if (planes.isNotEmpty)
                        PrimaryButton(
                          key: const Key('cortes_compartir'),
                          texto: 'Mandar plan al taller',
                          icono: Icons.share_rounded,
                          onPressed: () => SharePlus.instance.share(ShareParams(
                            text: OptimizadorCortes.texto(planes, folio: p.folio),
                            subject: 'Plan de corte ${p.folio}',
                          )),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        'Las medidas son las de la cotización. Revisa el plan antes de '
                        'cortar: es una sugerencia para aprovechar mejor la hoja.',
                        textAlign: TextAlign.center,
                        style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                      ),
                    ]),
                  ),
                ),
        ),
      ),
    );
  }
}

class _Plan extends StatelessWidget {
  const _Plan({required this.plan});
  final PlanCorte plan;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final k = CristalTheme.of(context);
    final pct = (plan.aprovechamiento * 100).round();
    final tono = pct >= 75 ? k.exito : (pct >= 50 ? k.advertencia : k.peligro);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(plan.material, style: t.titleMedium)),
            Chip(
              label: Text('$pct % aprovechado'),
              backgroundColor: tono.fondo,
              labelStyle: TextStyle(color: tono.contenido),
            ),
          ]),
          Text('${plan.hojas.length} hoja(s) · ${plan.totalPiezas} pieza(s) · '
              'sobrante ${plan.desperdicioM2.toStringAsFixed(2)} m²'),
          const SizedBox(height: 10),
          LayoutBuilder(builder: (context, caja) {
            final columnas = caja.maxWidth >= 700 ? 3 : (caja.maxWidth >= 420 ? 2 : 1);
            final ancho = (caja.maxWidth - (columnas - 1) * 10) / columnas;
            return Wrap(spacing: 10, runSpacing: 10, children: [
              for (var i = 0; i < plan.hojas.length; i++)
                SizedBox(
                  width: ancho,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Hoja ${i + 1} · ${(plan.hojas[i].aprovechamiento * 100).round()} %',
                        style: t.labelLarge),
                    const SizedBox(height: 4),
                    AspectRatio(
                      aspectRatio: plan.hojaAncho / plan.hojaAlto,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeOutCubic,
                        builder: (context, v, _) => CustomPaint(
                          painter: _HojaPainter(
                            hoja: plan.hojas[i],
                            progreso: v,
                            vidrio: k.muestras['claro']!,
                            pieza: Theme.of(context).colorScheme.primary,
                            texto: Theme.of(context).colorScheme.onPrimary,
                            borde: Theme.of(context).colorScheme.outline,
                          ),
                        ),
                      ),
                    ),
                  ]),
                ),
            ]);
          }),
          if (plan.noCaben.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('No caben en la hoja (pedir aparte): '
                '${plan.noCaben.map((p) => '${p.anchoCm.toStringAsFixed(0)}×${p.altoCm.toStringAsFixed(0)}').join(', ')}',
                style: TextStyle(color: k.peligro.contenido)),
          ],
        ]),
      ),
    );
  }
}

/// Dibuja una hoja con sus piezas a escala.
class _HojaPainter extends CustomPainter {
  _HojaPainter({
    required this.hoja,
    required this.progreso,
    required this.vidrio,
    required this.pieza,
    required this.texto,
    required this.borde,
  });

  final HojaCortada hoja;
  final double progreso;
  final Color vidrio;
  final Color pieza;
  final Color texto;
  final Color borde;

  @override
  void paint(Canvas canvas, Size size) {
    final ex = size.width / hoja.anchoCm;
    final ey = size.height / hoja.altoCm;
    final fondo = Offset.zero & size;
    canvas
      ..drawRect(fondo, Paint()..color = vidrio.withValues(alpha: 0.35))
      ..drawRect(
          fondo,
          Paint()
            ..style = PaintingStyle.stroke
            ..color = borde
            ..strokeWidth = 1);
    final visibles = (hoja.piezas.length * progreso).ceil();
    for (var i = 0; i < visibles && i < hoja.piezas.length; i++) {
      final c = hoja.piezas[i];
      final r = Rect.fromLTWH(c.x * ex, c.y * ey, c.ancho * ex, c.alto * ey).deflate(0.8);
      canvas
        ..drawRect(r, Paint()..color = pieza.withValues(alpha: 0.78 - (i % 3) * 0.12))
        ..drawRect(
            r,
            Paint()
              ..style = PaintingStyle.stroke
              ..color = Colors.white.withValues(alpha: 0.8)
              ..strokeWidth = 1);
      final etiqueta = '${c.ancho.toStringAsFixed(0)}×${c.alto.toStringAsFixed(0)}';
      final tp = TextPainter(
        text: TextSpan(
            text: etiqueta,
            style: TextStyle(color: texto, fontSize: (r.shortestSide / 4).clamp(7.0, 12.0))),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout(maxWidth: r.width);
      if (tp.width <= r.width && tp.height <= r.height) {
        tp.paint(canvas, r.center - Offset(tp.width / 2, tp.height / 2));
      }
    }
  }

  @override
  bool shouldRepaint(_HojaPainter old) =>
      old.hoja != hoja || old.progreso != progreso || old.pieza != pieza;
}
