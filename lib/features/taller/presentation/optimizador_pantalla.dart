import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/utilidades/dinero.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/hoja.dart';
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
    final a = Numero.desdeTexto(_ancho.text) ?? 0;
    final h = Numero.desdeTexto(_alto.text) ?? 0;
    return (a, h);
  }

  /// Más piezas que esto tardarían demasiado en acomodarse en el teléfono.
  static const _maximo = 1500;

  /// Último acomodo y con qué datos se hizo: no se repite en cada redibujo
  /// (p. ej. mientras sale el teclado).
  (Object, List<PlanCorte>)? _calculado;

  List<PlanCorte> _acomodar(Presupuesto p, double hw, double hh) {
    final clave = (p.id, p.actualizadoEn, hw, hh, _separacion, _giro);
    if (_calculado?.$1 != clave) {
      _calculado = (
        clave,
        OptimizadorCortes.desdePresupuesto(
          p,
          hojaAncho: hw,
          hojaAlto: hh,
          separacionCm: _separacion,
          permitirGiro: _giro,
        ),
      );
    }
    return _calculado!.$2;
  }

  @override
  Widget build(BuildContext context) {
    final asincrono = ref.watch(presupuestosProvider);
    final p = (asincrono.value ?? const <Presupuesto>[]).where((x) => x.id == widget.presupuestoId).firstOrNull;
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    final (hw, hh) = _medidaHoja;
    final valida = hw >= 20 && hh >= 20;
    if (p == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Optimizar cortes')),
        body: asincrono.isLoading
            ? const ListaEsqueleto()
            : const EstadoVacio(icono: Iconos.sinResultados, titulo: 'Esta cotización ya no existe'),
      );
    }
    final piezas = p.elementos.fold<int>(0, (s, e) => s + e.cantidad);
    final muchas = piezas > _maximo;
    final planes = !valida || muchas ? const <PlanCorte>[] : _acomodar(p, hw, hh);
    const numero = TextInputType.numberWithOptions(decimal: true);
    final hojas = planes.fold<int>(0, (s, x) => s + x.hojas.length);
    return Scaffold(
      appBar: AppBar(title: Text('Cortes ${p.folio}')),
      body: FondoApp(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 4, 16, 24)),
              children: [
                if (planes.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(hojas == 1 ? '1 hoja' : '$hojas hojas', style: t.displaySmall),
                        Text(
                          'de ${hw.toStringAsFixed(0)} × ${hh.toStringAsFixed(0)} cm para cortar todo',
                          style: t.bodyMedium?.copyWith(color: k.tenue),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
                if (muchas)
                  Nota(
                    'Son ${Numero.corto(piezas)} piezas y aquí se acomodan hasta ${Numero.corto(_maximo)}. '
                    'Revisa que la cantidad esté bien.',
                    tono: k.advertencia,
                    icono: Iconos.aviso,
                  )
                else if (!valida)
                  Nota(
                    'Escribe un tamaño de hoja válido (mínimo 20 × 20 cm).',
                    tono: k.advertencia,
                    icono: Iconos.regla,
                  )
                else
                  for (final plan in planes) _Plan(plan: plan),
                Seccion(
                  titulo: 'Tamaño de la hoja',
                  enHoja: true,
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
                    icono: Iconos.compartir,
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
                  style: t.bodySmall?.copyWith(color: k.tenue),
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
    final k = Showroom.of(context);
    final pct = (plan.aprovechamiento * 100).round();
    final hojas = plan.hojas.length, piezas = plan.totalPiezas;
    return Hoja(
      margen: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: Text(plan.material, style: t.titleMedium)),
              const SizedBox(width: 12),
              Text('$pct %', style: t.titleMedium),
            ],
          ),
          Text(
            '${hojas == 1 ? '1 hoja' : '$hojas hojas'}, ${piezas == 1 ? '1 pieza' : '$piezas piezas'}, '
            'sobran ${plan.desperdicioM2.toStringAsFixed(2)} m²',
            style: t.bodySmall?.copyWith(color: k.tenue),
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
                                  sobrante: k.suave,
                                  orilla: k.marcado,
                                  vidrio: k.vidrio,
                                  texto: k.tinta,
                                  estilo: t.titleSmall ?? const TextStyle(fontSize: 15),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Hoja ${i + 1}, se aprovecha ${(hoja.aprovechamiento * 100).round()} %',
                            style: t.bodySmall?.copyWith(color: k.tenue),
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
              icono: Iconos.ampliar,
              margen: const EdgeInsets.only(top: 12),
            ),
        ],
      ),
    );
  }
}

/// Dibuja una hoja con sus piezas a escala: lo teñido son los vidrios que
/// salen de ella y lo claro, el sobrante.
class _HojaPainter extends CustomPainter {
  _HojaPainter({
    required this.hoja,
    required this.progreso,
    required this.sobrante,
    required this.orilla,
    required this.vidrio,
    required this.texto,
    required this.estilo,
  });

  final HojaCortada hoja;
  final double progreso;
  final Color sobrante;
  final Color orilla;
  final Color vidrio;
  final Color texto;
  final TextStyle estilo;

  @override
  void paint(Canvas canvas, Size size) {
    const g = 1.0;
    final todo = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(6));
    canvas
      ..drawRRect(todo, Paint()..color = sobrante)
      ..drawRRect(
        todo.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = orilla,
      );
    final ex = (size.width - g * 2) / hoja.anchoCm;
    final ey = (size.height - g * 2) / hoja.altoCm;
    final relleno = Paint()..color = vidrio.withValues(alpha: 0.20);
    final canto = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = vidrio;
    final visibles = (hoja.piezas.length * progreso).ceil();
    for (var i = 0; i < visibles && i < hoja.piezas.length; i++) {
      final c = hoja.piezas[i];
      final r = Rect.fromLTWH(g + c.x * ex, g + c.y * ey, c.ancho * ex, c.alto * ey).deflate(1.2);
      final vidrio = RRect.fromRectAndRadius(r, const Radius.circular(3));
      canvas
        ..drawRRect(vidrio, relleno)
        ..drawRRect(vidrio, canto);
      final tp = TextPainter(
        text: TextSpan(
          text: '${c.ancho.toStringAsFixed(0)}×${c.alto.toStringAsFixed(0)}',
          style: estilo.copyWith(color: texto, fontSize: (r.shortestSide / 3.8).clamp(9.0, 16.0)),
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
      old.hoja != hoja || old.progreso != progreso || old.vidrio != vidrio || old.sobrante != sobrante;
}
