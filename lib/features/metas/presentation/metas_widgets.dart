import 'dart:math' as math;

import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/rutas.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/glass_card.dart';
import '../data/metas_provider.dart';
import '../domain/metas.dart';
import '../domain/premios.dart';
import 'premios_widgets.dart';

/// Anillo de avance animado con el porcentaje en medio.
class AnilloMeta extends StatelessWidget {
  const AnilloMeta({super.key, required this.fraccion, this.tam = 84, this.centro});
  final double fraccion;
  final double tam;
  final Widget? centro;

  @override
  Widget build(BuildContext context) {
    final k = CristalTheme.of(context);
    final c = Theme.of(context).colorScheme;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: fraccion),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => SizedBox(
        width: tam,
        height: tam,
        child: CustomPaint(
          painter: _Anillo(v, k.encabezado, c.surfaceContainerHighest),
          child: Center(child: centro),
        ),
      ),
    );
  }
}

class _Anillo extends CustomPainter {
  _Anillo(this.v, this.colores, this.fondo);
  final double v;
  final List<Color> colores;
  final Color fondo;

  @override
  void paint(Canvas canvas, Size s) {
    final grosor = s.width * 0.11;
    final r = Rect.fromLTWH(grosor / 2, grosor / 2, s.width - grosor, s.height - grosor);
    canvas.drawArc(
      r,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = fondo
        ..style = PaintingStyle.stroke
        ..strokeWidth = grosor,
    );
    if (v <= 0) return;
    canvas.drawArc(
      r,
      -math.pi / 2,
      math.pi * 2 * v,
      false,
      Paint()
        ..shader = SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: math.pi * 1.5,
          colors: [...colores, colores.first],
          transform: const GradientRotation(-math.pi / 2),
        ).createShader(r)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = grosor,
    );
  }

  @override
  bool shouldRepaint(_Anillo o) => o.v != v || o.fondo != fondo;
}

/// Lluvia de confeti encima de todo (no bloquea toques). Se quita sola.
void lanzarConfeti(BuildContext context) {
  if (!AnimacionesContinuas.en(context)) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late final OverlayEntry entrada;
  entrada = OverlayEntry(
    builder: (_) => IgnorePointer(child: _Confeti(alTerminar: () => entrada.remove())),
  );
  overlay.insert(entrada);
}

class _Confeti extends StatefulWidget {
  const _Confeti({required this.alTerminar});
  final VoidCallback alTerminar;

  @override
  State<_Confeti> createState() => _ConfetiState();
}

class _ConfetiState extends State<_Confeti> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800))
    ..forward().whenComplete(widget.alTerminar);
  final _azar = math.Random();
  late final List<_Pedazo> _pedazos = List.generate(
    90,
    (_) => _Pedazo(
      x: _azar.nextDouble(),
      retraso: _azar.nextDouble() * 0.35,
      velocidad: 0.7 + _azar.nextDouble() * 0.6,
      giro: _azar.nextDouble() * math.pi * 2,
      vaiven: (_azar.nextDouble() - 0.5) * 0.18,
      color: _colores[_azar.nextInt(_colores.length)],
      tam: 6 + _azar.nextDouble() * 6,
    ),
  );

  static const _colores = [
    Color(0xFF38BDF8),
    Color(0xFF818CF8),
    Color(0xFFF472B6),
    Color(0xFFFACC15),
    Color(0xFF34D399),
    Color(0xFFFB923C),
  ];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, _) => CustomPaint(size: Size.infinite, painter: _PintaConfeti(_pedazos, _c.value)),
  );
}

class _Pedazo {
  _Pedazo({
    required this.x,
    required this.retraso,
    required this.velocidad,
    required this.giro,
    required this.vaiven,
    required this.color,
    required this.tam,
  });
  final double x, retraso, velocidad, giro, vaiven, tam;
  final Color color;
}

class _PintaConfeti extends CustomPainter {
  _PintaConfeti(this.pedazos, this.t);
  final List<_Pedazo> pedazos;
  final double t;

  @override
  void paint(Canvas canvas, Size s) {
    for (final p in pedazos) {
      final avance = ((t - p.retraso) / (1 - p.retraso)).clamp(0.0, 1.0);
      if (avance <= 0) continue;
      final y = -20 + avance * p.velocidad * (s.height + 40);
      final x = (p.x + math.sin(avance * 8 + p.giro) * p.vaiven) * s.width;
      final opacidad = avance > 0.85 ? (1 - avance) / 0.15 : 1.0;
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(p.giro + avance * 10)
        ..drawRect(
          Rect.fromCenter(center: Offset.zero, width: p.tam, height: p.tam * 0.55),
          Paint()..color = p.color.withValues(alpha: opacidad),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_PintaConfeti o) => o.t != t;
}

/// Pide la meta de ventas del mes (en pesos).
Future<void> editarMeta(BuildContext context, WidgetRef ref) async {
  final actual = ref.read(metaMensualProvider);
  final r = await showDialog<int>(
    context: context,
    builder: (_) => _DialogoMeta(actual: actual),
  );
  if (r == null) return;
  await ref.read(metaMensualProvider.notifier).guardar(r);
  if (!context.mounted) return;
  final resumen = ref.read(resumenMetasProvider);
  if (await ref.read(metaMensualProvider.notifier).celebrarSiToca(resumen.meta, DateTime.now()) && context.mounted) {
    lanzarConfeti(context);
  }
}

/// El cuadro es dueño de su controlador: se libera cuando el cuadro termina
/// de cerrarse, no antes (si no, truena durante la animación de salida).
class _DialogoMeta extends StatefulWidget {
  const _DialogoMeta({required this.actual});
  final int actual;

  @override
  State<_DialogoMeta> createState() => _DialogoMetaState();
}

class _DialogoMetaState extends State<_DialogoMeta> {
  late final _control = TextEditingController(text: widget.actual > 0 ? '${widget.actual ~/ 100}' : '');

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Meta de ${Metas.nombreMes(DateTime.now())}'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('¿Cuánto quieres vender (cotizaciones aprobadas) este mes?'),
          const SizedBox(height: 12),
          TextField(
            key: const Key('meta_monto'),
            controller: _control,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(prefixText: r'$ ', labelText: 'Meta en pesos'),
          ),
        ],
      ),
    ),
    actions: [
      if (widget.actual > 0) TextButton(onPressed: () => Navigator.pop(context, 0), child: const Text('Quitar meta')),
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
      FilledButton(
        key: const Key('meta_guardar'),
        onPressed: () => Navigator.pop(context, (int.tryParse(_control.text) ?? 0) * 100),
        child: const Text('Guardar'),
      ),
    ],
  );
}

/// Chip pequeño (racha, nivel).
class ChipMeta extends StatelessWidget {
  const ChipMeta({super.key, required this.icono, required this.texto, this.color});
  final IconData icono;
  final String texto;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: (color ?? c.primary).withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 16, color: color ?? c.primary),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta de Inicio: meta del mes, racha, nivel y reto del día.
class MetaTarjeta extends ConsumerStatefulWidget {
  const MetaTarjeta({super.key});

  @override
  ConsumerState<MetaTarjeta> createState() => _MetaTarjetaState();
}

class _MetaTarjetaState extends ConsumerState<MetaTarjeta> {
  @override
  Widget build(BuildContext context) {
    final r = ref.watch(resumenMetasProvider);
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final m = r.meta;
    final mes = Metas.nombreMes(DateTime.now());

    // Confeti la primera vez que se ve la meta cumplida en el mes.
    ref.listen(resumenMetasProvider, (antes, ahora) async {
      if (ahora.meta.cumplida && !(antes?.meta.cumplida ?? false)) {
        if (await ref.read(metaMensualProvider.notifier).celebrarSiToca(ahora.meta, DateTime.now()) &&
            context.mounted) {
          lanzarConfeti(context);
        }
      }
    });

    final premios = ref.watch(resumenPremiosProvider);
    final k = CristalTheme.of(context);

    // Qué se gana: al cumplir la meta, el trofeo del mes; si no, el siguiente
    // premio por logro.
    Widget? premio;
    if (m.definida && !m.cumplida) {
      premio = _LineaPremio(
        premio: Premios.trofeoDelMes(DateTime.now()),
        titulo: 'Premio al llegar: Trofeo de $mes',
        detalle: 'Y la corona para Vidrín la primera vez',
        fraccion: m.fraccion,
      );
    } else if (premios.siguiente case final sig?) {
      premio = _LineaPremio(
        premio: sig.premio,
        titulo: 'Próximo premio: ${sig.premio.titulo}',
        detalle: '${sig.logro.descripcion} · ${sig.logro.actual.clamp(0, sig.logro.objetivo)}/${sig.logro.objetivo}',
        fraccion: sig.logro.fraccion,
      );
    }

    return GlassCard(
      key: const Key('meta_tarjeta'),
      // Sin meta, tocar la tarjeta abre directo el cuadro para ponerla.
      onTap: () => m.definida ? context.push(Rutas.metas) : editarMeta(context, ref),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AnilloMeta(
                fraccion: m.fraccion,
                tam: 88,
                centro: m.definida
                    ? Text('${m.porcentaje}%', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800))
                    : Icon(Icons.flag_rounded, color: c.primary, size: 30),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Meta de $mes', style: t.labelMedium?.copyWith(color: c.onSurfaceVariant)),
                    const SizedBox(height: 2),
                    if (!m.definida) ...[
                      Text('¿Cuánto quieres vender?', style: t.titleMedium),
                      Text(
                        'Ponte una meta y gana premios al cumplirla.',
                        style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                      ),
                      TextButton(
                        key: const Key('meta_poner'),
                        style: TextButton.styleFrom(padding: EdgeInsets.zero),
                        onPressed: () => editarMeta(context, ref),
                        child: const Text('Poner meta'),
                      ),
                    ] else ...[
                      Text(
                        Dinero.formatear(m.vendidoCentavos),
                        style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        m.cumplida
                            ? '¡Meta cumplida! 🎉'
                            : 'de ${Dinero.formatear(m.metaCentavos)} · '
                                  '${Dinero.formatear(m.porDiaCentavos)} por día',
                        style: t.bodySmall?.copyWith(
                          color: m.cumplida ? c.primary : c.onSurfaceVariant,
                          fontWeight: m.cumplida ? FontWeight.w700 : null,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChipMeta(
                icono: Icons.local_fire_department_rounded,
                texto: r.racha == 1 ? 'Racha 1 día' : 'Racha ${r.racha} días',
                color: const Color(0xFFF97316),
              ),
              ChipMeta(icono: Icons.workspace_premium_rounded, texto: 'Nivel ${r.nivel.numero} · ${r.nivel.nombre}'),
              ChipMeta(
                icono: Icons.bolt_rounded,
                texto: 'Reto ${r.hoy.clamp(0, Metas.retoDiario)}/${Metas.retoDiario} hoy',
                color: const Color(0xFFEAB308),
              ),
            ],
          ),
          if (premio != null) ...[
            const SizedBox(height: 12),
            InkWell(
              key: const Key('meta_ver_premios'),
              borderRadius: BorderRadius.circular(16),
              onTap: () => context.push(Rutas.metas),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: k.accion.first.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: k.accion.first.withValues(alpha: 0.30)),
                ),
                child: premio,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Renglón "qué te ganas": dibujo del premio, texto y barrita de avance.
class _LineaPremio extends StatelessWidget {
  const _LineaPremio({required this.premio, required this.titulo, required this.detalle, required this.fraccion});
  final Premio premio;
  final String titulo;
  final String detalle;
  final double fraccion;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final k = CristalTheme.of(context);
    return Row(
      children: [
        PremioIcono(premio, tam: 36),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.labelLarge),
              Text(
                detalle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.labelSmall?.copyWith(color: c.onSurfaceVariant),
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: fraccion,
                  minHeight: 6,
                  color: k.accion.last,
                  backgroundColor: c.surfaceContainerHighest,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

IconData iconoLogro(String id) => switch (id) {
  'primera' => Icons.rocket_launch_rounded,
  'reto' => Icons.bolt_rounded,
  'diez' => Icons.speed_rounded,
  'venta' => Icons.handshake_rounded,
  'racha3' => Icons.local_fire_department_rounded,
  'clientes' => Icons.groups_rounded,
  'racha7' => Icons.whatshot_rounded,
  'cierres' => Icons.emoji_events_rounded,
  'meta' => Icons.flag_rounded,
  'fieles' => Icons.favorite_rounded,
  'ticket' => Icons.diamond_rounded,
  'mes20' => Icons.calendar_month_rounded,
  'cierres25' => Icons.star_rounded,
  'racha30' => Icons.all_inclusive_rounded,
  'cien' => Icons.workspace_premium_rounded,
  _ => Icons.military_tech_rounded,
};

/// Color de la insignia según qué tan difícil es el logro.
List<Color> coloresRareza(Rareza r) => switch (r) {
  Rareza.comun => const [Color(0xFF64748B), Color(0xFF94A3B8)],
  Rareza.raro => const [Color(0xFF0284C7), Color(0xFF38BDF8)],
  Rareza.epico => const [Color(0xFF7C3AED), Color(0xFFC084FC)],
  Rareza.legendario => const [Color(0xFFD97706), Color(0xFFFCD34D)],
};

/// Pantalla de metas: meta del mes, nivel, racha, reto y logros.
class MetasPantalla extends ConsumerWidget {
  const MetasPantalla({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(resumenMetasProvider);
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final m = r.meta;
    final ancho = MediaQuery.sizeOf(context).width;
    final columnas = ancho >= 900 ? 4 : (ancho >= 600 ? 3 : 2);

    return Scaffold(
      appBar: AppBar(title: const Text('Metas y premios')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            key: const Key('metas_pantalla'),
            padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + MediaQuery.paddingOf(context).bottom),
            children: [
              GlassCard(
                child: Column(
                  children: [
                    AnilloMeta(
                      fraccion: m.fraccion,
                      tam: 150,
                      centro: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(m.definida ? '${m.porcentaje}%' : '—', style: t.headlineMedium),
                          Text(Metas.nombreMes(DateTime.now()), style: t.bodySmall),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (m.definida) ...[
                      Text(
                        '${Dinero.formatear(m.vendidoCentavos)} de ${Dinero.formatear(m.metaCentavos)}',
                        style: t.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        m.cumplida
                            ? '¡La cumpliste! Todo lo que vendas ya es extra.'
                            : 'Te faltan ${Dinero.formatear(m.faltanCentavos)}: '
                                  '${Dinero.formatear(m.porDiaCentavos)} por día en los '
                                  '${m.diasRestantes} días que quedan.',
                        textAlign: TextAlign.center,
                        style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                      ),
                    ] else
                      Text('Ponte una meta de ventas para este mes.', style: t.bodyMedium, textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    FilledButton.tonalIcon(
                      onPressed: () => editarMeta(context, ref),
                      icon: const Icon(Icons.edit_rounded),
                      label: Text(m.definida ? 'Cambiar meta' : 'Poner meta'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.workspace_premium_rounded),
                        const SizedBox(width: 8),
                        Expanded(child: Text('Nivel ${r.nivel.numero}: ${r.nivel.nombre}', style: t.titleMedium)),
                        Text('${r.nivel.xp} XP', style: t.labelLarge),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: r.nivel.fraccion),
                        duration: const Duration(milliseconds: 900),
                        builder: (_, v, _) => LinearProgressIndicator(value: v, minHeight: 10),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      r.nivel.hasta == null
                          ? '¡Nivel máximo!'
                          : 'Te faltan ${r.nivel.faltan} XP para el siguiente nivel. '
                                'Ganas 10 por cotización y 50 por cada una aprobada.',
                      style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChipMeta(
                          icono: Icons.local_fire_department_rounded,
                          texto: r.racha == 1 ? '1 día seguido cotizando' : '${r.racha} días seguidos cotizando',
                          color: const Color(0xFFF97316),
                        ),
                        ChipMeta(
                          icono: Icons.bolt_rounded,
                          texto: r.hoy >= Metas.retoDiario
                              ? '¡Reto del día cumplido!'
                              : 'Reto del día: ${r.hoy}/${Metas.retoDiario} cotizaciones',
                          color: const Color(0xFFEAB308),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: Text('Logros', style: t.titleMedium)),
                  Text(
                    '${r.logrados} de ${r.logros.length}',
                    style: t.labelLarge?.copyWith(color: Theme.of(context).colorScheme.primary),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  key: const Key('logros_coleccion'),
                  value: r.logros.isEmpty ? 0 : r.logrados / r.logros.length,
                  minHeight: 8,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  for (final rz in Rareza.values)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(colors: coloresRareza(rz)),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(rz.nombre, style: t.labelSmall),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: columnas,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.82,
                children: [for (final l in r.logros) _LogroCelda(l)],
              ),
              const SizedBox(height: 20),
              SeccionPremios(columnas: columnas + 1),
            ],
          ),
        ),
      ),
    );
  }
}

class _LogroCelda extends StatelessWidget {
  const _LogroCelda(this.l);
  final Logro l;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final colores = coloresRareza(l.rareza);
    final tinta = Theme.of(context).brightness == Brightness.dark ? colores.last : colores.first;
    return GlassCard(
      key: Key('logro_${l.id}'),
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 52,
            height: 52,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Anillo de avance alrededor de la insignia.
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: l.fraccion,
                    strokeWidth: 3.5,
                    strokeCap: StrokeCap.round,
                    color: tinta,
                    backgroundColor: c.surfaceContainerHighest,
                  ),
                ),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: l.logrado
                        ? LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colores)
                        : null,
                    color: l.logrado ? null : c.surfaceContainerHighest,
                    boxShadow: l.logrado
                        ? [BoxShadow(color: colores.last.withValues(alpha: 0.45), blurRadius: 14)]
                        : null,
                  ),
                  child: Icon(
                    l.logrado ? iconoLogro(l.id) : Icons.lock_outline_rounded,
                    size: 22,
                    color: l.logrado ? Colors.white : c.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l.titulo,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.titleSmall,
          ),
          Text(
            l.descripcion,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: tinta.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              l.logrado ? '${l.rareza.nombre} · ¡Logrado!' : '${l.rareza.nombre} · ${l.actual.clamp(0, l.objetivo)}/${l.objetivo}',
              style: t.labelSmall?.copyWith(color: tinta, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class NivelClienteTarjeta extends StatelessWidget {
  const NivelClienteTarjeta({super.key, required this.ganados});
  final int ganados;

  static const _colores = {
    'Bronce': Color(0xFFB45309),
    'Plata': Color(0xFF94A3B8),
    'Oro': Color(0xFFEAB308),
    'Diamante': Color(0xFF38BDF8),
  };

  @override
  Widget build(BuildContext context) {
    final n = NivelCliente.de(ganados);
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final color = _colores[n.nombre] ?? c.primary;
    return GlassCard(
      key: const Key('nivel_cliente'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.diamond_rounded, color: color, size: 30),
              const SizedBox(width: 8),
              Expanded(child: Text('Cliente ${n.nombre}', style: t.titleMedium)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: n.fraccion),
              duration: const Duration(milliseconds: 900),
              builder: (_, v, _) => LinearProgressIndicator(value: v, minHeight: 10, color: color),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            n.siguiente == null
                ? '¡Tienes el nivel más alto! Gracias por tu preferencia.'
                : 'Te faltan ${n.faltan} puntos para ser cliente ${n.siguiente}.',
            style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
