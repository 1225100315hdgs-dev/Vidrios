import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/theme/fachada_theme.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/primary_button.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../domain/optimizador_cortes.dart';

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
        : OptimizadorCortes.desdePresupuesto(
            p,
            hojaAncho: hw,
            hojaAlto: hh,
            separacionCm: _separacion,
            permitirGiro: _giro,
          );

    if (p == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Optimizar cortes')),
        body: const ListaEsqueleto(),
      );
    }
    const numero = TextInputType.numberWithOptions(decimal: true);
    final hojas = planes.fold<int>(0, (s, x) => s + x.hojas.length);
    return Scaffold(
      appBar: AppBar(title: Text('Cortes ${p.folio}')),
      body: FondoApp(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              padding: Espacios.lista(context, const EdgeInsets.fromLTRB(20, 4, 20, 24)),
              children: [
                if (planes.isNotEmpty) ...[
                  Text(hojas == 1 ? '1 hoja' : '$hojas hojas', style: AppTheme.rotulo(66)),
                  const SizedBox(height: 10),
                  Text(
                    'de ${hw.toStringAsFixed(0)} × ${hh.toStringAsFixed(0)} cm para cortar todo',
                    style: t.titleMedium,
                  ),
                  const SizedBox(height: 26),
                ],
                if (!valida)
                  Nota(
                    'Escribe un tamaño de hoja válido (mínimo 20 × 20 cm).',
                    tono: FachadaTheme.of(context).advertencia,
                    icono: Icons.straighten_rounded,
                  )
                else
                  for (final plan in planes) _Plan(plan: plan),
                Seccion(
                  titulo: 'Tamaño de la hoja',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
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
                        ],
                      ),
                      if (_personalizada) ...[
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _ancho,
                                keyboardType: numero,
                                decoration: const InputDecoration(labelText: 'Ancho', suffixText: 'cm'),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: Text('×', style: t.titleMedium),
                            ),
                            Expanded(
                              child: TextField(
                                controller: _alto,
                                keyboardType: numero,
                                decoration: const InputDecoration(labelText: 'Alto', suffixText: 'cm'),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 18),
                      Text(
                        'Separación entre cortes: '
                        '${_separacion == 0 ? 'ninguna (rayado)' : '${_separacion.toStringAsFixed(1)} cm'}',
                        style: t.titleSmall,
                      ),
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
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                if (planes.isNotEmpty)
                  PrimaryButton(
                    key: const Key('cortes_compartir'),
                    texto: 'Mandar plan al taller',
                    icono: Icons.share_rounded,
                    onPressed: () => SharePlus.instance.share(
                      ShareParams(
                        text: OptimizadorCortes.texto(planes, folio: p.folio),
                        subject: 'Plan de corte ${p.folio}',
                      ),
                    ),
                  ),
                const SizedBox(height: 14),
                Text(
                  'Las medidas son las de la cotización. Revisa el plan antes de '
                  'cortar: es una sugerencia para aprovechar mejor la hoja.',
                  style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// El corte de un material: sus hojas dibujadas a escala.
class _Plan extends StatelessWidget {
  const _Plan({required this.plan});
  final PlanCorte plan;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final k = FachadaTheme.of(context);
    final c = Theme.of(context).colorScheme;
    final pct = (plan.aprovechamiento * 100).round();
    final hojas = plan.hojas.length, piezas = plan.totalPiezas;
    return Padding(
      padding: const EdgeInsets.only(bottom: 34),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: Text(plan.material, style: t.headlineMedium)),
              const SizedBox(width: 12),
              Text('$pct %', style: t.headlineMedium),
            ],
          ),
          Text(
            '${hojas == 1 ? '1 hoja' : '$hojas hojas'}, ${piezas == 1 ? '1 pieza' : '$piezas piezas'}, '
            'sobran ${plan.desperdicioM2.toStringAsFixed(2)} m²',
            style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, caja) {
              final columnas = caja.maxWidth >= 700 ? 3 : (caja.maxWidth >= 480 ? 2 : 1);
              final ancho = (caja.maxWidth - (columnas - 1) * 14) / columnas;
              return Wrap(
                spacing: 14,
                runSpacing: 18,
                children: [
                  for (final (i, hoja) in plan.hojas.indexed)
                    SizedBox(
                      width: ancho,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AspectRatio(
                            aspectRatio: plan.hojaAncho / plan.hojaAlto,
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: 1),
                              duration: const Duration(milliseconds: 500),
                              curve: Curves.easeOutCubic,
                              builder: (context, v, _) => CustomPaint(
                                painter: _HojaPainter(
                                  hoja: hoja,
                                  progreso: v,
                                  marco: c.onSurface,
                                  sobrante: c.surfaceContainerHighest,
                                  pieza: Pintura.cielo.muro(Theme.of(context).brightness),
                                  texto: Pintura.cielo.tinta(Theme.of(context).brightness),
                                  estilo: t.titleMedium ?? const TextStyle(fontSize: 16),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Hoja ${i + 1}, se aprovecha ${(hoja.aprovechamiento * 100).round()} %',
                            style: t.titleSmall,
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
          if (plan.noCaben.isNotEmpty)
            Nota(
              'No caben en la hoja (pedir aparte): '
              '${plan.noCaben.map((p) => '${p.anchoCm.toStringAsFixed(0)}×${p.altoCm.toStringAsFixed(0)}').join(', ')}',
              tono: k.peligro,
              icono: Icons.open_in_full_rounded,
              margen: const EdgeInsets.only(top: 12),
            ),
        ],
      ),
    );
  }
}

/// Dibuja una hoja con sus piezas a escala: la hoja es el marco y las piezas,
/// los vidrios que salen de ella.
class _HojaPainter extends CustomPainter {
  _HojaPainter({
    required this.hoja,
    required this.progreso,
    required this.marco,
    required this.sobrante,
    required this.pieza,
    required this.texto,
    required this.estilo,
  });

  final HojaCortada hoja;
  final double progreso;
  final Color marco;
  final Color sobrante;
  final Color pieza;
  final Color texto;
  final TextStyle estilo;

  @override
  void paint(Canvas canvas, Size size) {
    const g = 5.0;
    canvas
      ..drawRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)), Paint()..color = marco)
      ..drawRect((Offset.zero & size).deflate(g), Paint()..color = sobrante);
    final ex = (size.width - g * 2) / hoja.anchoCm;
    final ey = (size.height - g * 2) / hoja.altoCm;
    final visibles = (hoja.piezas.length * progreso).ceil();
    for (var i = 0; i < visibles && i < hoja.piezas.length; i++) {
      final c = hoja.piezas[i];
      final r = Rect.fromLTWH(g + c.x * ex, g + c.y * ey, c.ancho * ex, c.alto * ey).deflate(1.2);
      canvas.drawRect(r, Paint()..color = pieza);
      final tp = TextPainter(
        text: TextSpan(
          text: '${c.ancho.toStringAsFixed(0)}×${c.alto.toStringAsFixed(0)}',
          style: estilo.copyWith(color: texto, fontSize: (r.shortestSide / 3.4).clamp(9.0, 20.0)),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      // En las piezas angostas y altas la medida va de lado.
      if (tp.width <= r.width - 6 && tp.height <= r.height - 2) {
        tp.paint(canvas, r.center - Offset(tp.width / 2, tp.height / 2));
      } else if (tp.width <= r.height - 6 && tp.height <= r.width - 2) {
        canvas
          ..save()
          ..translate(r.center.dx, r.center.dy)
          ..rotate(-math.pi / 2);
        tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_HojaPainter old) =>
      old.hoja != hoja || old.progreso != progreso || old.pieza != pieza || old.marco != marco;
}
