import 'dart:math' as math;

import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/fachada_theme.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/bloque.dart';
import '../../../core/widgets/cerro.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/fachada.dart';
import '../data/metas_provider.dart';
import '../domain/metas.dart';
import '../domain/premios.dart';
import 'premios_widgets.dart';

/// Lluvia de papel picado encima de todo (no bloquea toques). Se quita sola.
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

  // Papel picado con las pinturas de la calle y la luz.
  static final _colores = [AppPalette.luz, for (final p in Pintura.calle) p.muro(Brightness.light)];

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

/// Dato corto con ícono (racha, nivel, reto).
class ChipMeta extends StatelessWidget {
  const ChipMeta({super.key, required this.icono, required this.texto});
  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 8, 14, 8),
      decoration: ShapeDecoration(color: c.surfaceContainerHighest, shape: const StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 17, color: c.onSurface),
          const SizedBox(width: 7),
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

/// Bloque de Inicio: lo que falta para la meta del mes, racha, nivel, reto
/// del día y el siguiente premio.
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

    // Papel picado la primera vez que se ve la meta cumplida en el mes.
    ref.listen(resumenMetasProvider, (antes, ahora) async {
      if (ahora.meta.cumplida && !(antes?.meta.cumplida ?? false)) {
        if (await ref.read(metaMensualProvider.notifier).celebrarSiToca(ahora.meta, DateTime.now()) &&
            context.mounted) {
          lanzarConfeti(context);
        }
      }
    });

    final premios = ref.watch(resumenPremiosProvider);

    // Qué se gana: al cumplir la meta, el trofeo del mes; si no, el siguiente
    // premio por logro.
    Widget? premio;
    if (m.definida && !m.cumplida) {
      premio = _LineaPremio(
        premio: Premios.trofeoDelMes(DateTime.now()),
        titulo: 'Al llegar ganas el trofeo de $mes',
        detalle: 'Y la corona para Vidrín la primera vez',
      );
    } else if (premios.siguiente case final sig?) {
      premio = _LineaPremio(
        premio: sig.premio,
        titulo: 'Próximo premio: ${sig.premio.titulo}',
        detalle:
            '${sig.logro.descripcion}, llevas ${sig.logro.actual.clamp(0, sig.logro.objetivo)} de ${sig.logro.objetivo}',
      );
    }

    return Bloque(
      key: const Key('meta_tarjeta'),
      radio: 30,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      // Sin meta, tocar la tarjeta abre directo el cuadro para ponerla.
      onTap: () => m.definida ? context.push(Rutas.metas) : editarMeta(context, ref),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!m.definida) ...[
            Text('¿Cuánto quieres vender en $mes?', style: t.headlineSmall),
            const SizedBox(height: 6),
            Text(
              'Ponte una meta: cada venta enciende casas de tu cerro y ganas premios al cumplirla.',
              style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                key: const Key('meta_poner'),
                onPressed: () => editarMeta(context, ref),
                child: const Text('Poner meta'),
              ),
            ),
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.cumplida ? '¡Meta cumplida!' : 'Te faltan', style: t.titleSmall),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          Dinero.formatear(m.cumplida ? m.vendidoCentavos : m.faltanCentavos),
                          style: t.displaySmall,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text('${m.porcentaje} %', style: t.headlineMedium),
              ],
            ),
            const SizedBox(height: 12),
            HileraVentanas(valor: m.fraccion, alto: 22),
            const SizedBox(height: 10),
            Text(
              m.cumplida
                  ? 'Tu meta era de ${Dinero.formatear(m.metaCentavos)}. Lo que sigue ya es extra.'
                  : 'Para llegar a la meta de ${Dinero.formatear(m.metaCentavos)}: '
                        '${Dinero.formatear(m.porDiaCentavos)} por día.',
              style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChipMeta(
                icono: Icons.local_fire_department_rounded,
                texto: r.racha == 1 ? 'Racha 1 día' : 'Racha ${r.racha} días',
              ),
              ChipMeta(icono: Icons.workspace_premium_rounded, texto: 'Nivel ${r.nivel.numero}, ${r.nivel.nombre}'),
              ChipMeta(
                icono: Icons.bolt_rounded,
                texto: 'Reto ${r.hoy.clamp(0, Metas.retoDiario)}/${Metas.retoDiario} hoy',
              ),
            ],
          ),
          if (premio != null) ...[
            const SizedBox(height: 16),
            Divider(color: c.outlineVariant),
            InkWell(
              key: const Key('meta_ver_premios'),
              onTap: () => context.push(Rutas.metas),
              child: Padding(padding: const EdgeInsets.only(top: 14), child: premio),
            ),
          ],
        ],
      ),
    );
  }
}

/// Renglón "qué te ganas": dibujo del premio y texto.
class _LineaPremio extends StatelessWidget {
  const _LineaPremio({required this.premio, required this.titulo, required this.detalle});
  final Premio premio;
  final String titulo;
  final String detalle;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    return Row(
      children: [
        PremioIcono(premio, tam: 46),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.titleSmall),
              Text(
                detalle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right_rounded),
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

/// Pintura de cada rareza: qué tan difícil es el logro.
Pintura pinturaRareza(Rareza r) => switch (r) {
  Rareza.comun => Pintura.obsidiana,
  Rareza.raro => Pintura.anil,
  Rareza.epico => Pintura.jacaranda,
  Rareza.legendario => Pintura.cempasuchil,
};

/// Pantalla de metas: el cerro con el avance del mes, nivel, racha, reto,
/// logros (ventanas por encender) y premios.
class MetasPantalla extends ConsumerWidget {
  const MetasPantalla({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(resumenMetasProvider);
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final k = FachadaTheme.of(context);
    final b = Theme.of(context).brightness;
    final m = r.meta;
    final ancho = MediaQuery.sizeOf(context).width;
    final columnas = ancho >= 900 ? 5 : (ancho >= 600 ? 4 : 3);
    final semilla = (ref.watch(sesionActualProvider).negocioId ?? '').codeUnits.fold(
      11,
      (a, x) => (a * 31 + x) & 0xFFFF,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Metas y premios')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            key: const Key('metas_pantalla'),
            padding: EdgeInsets.fromLTRB(20, 4, 20, 24 + MediaQuery.paddingOf(context).bottom),
            children: [
              // El cerro con el avance del mes.
              ClipRRect(
                borderRadius: BorderRadius.circular(34),
                child: ColoredBox(
                  color: k.cielo,
                  child: SizedBox(
                    height: 330 + 120 * (Espacios.escala(context) - 1),
                    child: Stack(
                      children: [
                        Positioned(
                          top: 26,
                          right: 26,
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(color: k.astro, shape: BoxShape.circle),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Cerro(progreso: m.fraccion, semilla: semilla, alto: 210),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                m.definida ? '${m.porcentaje} %' : 'Sin meta',
                                style: t.displayLarge?.copyWith(color: k.sobreCielo),
                              ),
                              Text(
                                m.definida
                                    ? 'de tu meta de ${Metas.nombreMes(DateTime.now())}'
                                    : 'en ${Metas.nombreMes(DateTime.now())}, todavía',
                                style: t.titleMedium?.copyWith(color: k.sobreCielo),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (m.definida) ...[
                Text(
                  '${Dinero.formatear(m.vendidoCentavos)} de ${Dinero.formatear(m.metaCentavos)}',
                  style: t.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  m.cumplida
                      ? '¡La cumpliste! Todo lo que vendas ya es extra.'
                      : 'Te faltan ${Dinero.formatear(m.faltanCentavos)}: '
                            '${Dinero.formatear(m.porDiaCentavos)} por día en los '
                            '${m.diasRestantes} días que quedan.',
                  style: t.bodyLarge?.copyWith(color: c.onSurfaceVariant),
                ),
              ] else
                Text('Ponte una meta de ventas para este mes y enciende tu cerro.', style: t.bodyLarge),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton(
                  onPressed: () => editarMeta(context, ref),
                  child: Text(m.definida ? 'Cambiar meta' : 'Poner meta'),
                ),
              ),
              const SizedBox(height: 26),
              // Nivel del negocio.
              Bloque(
                pintura: Pintura.anil,
                radio: 30,
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
                child: Builder(
                  builder: (context) {
                    final sobre = Theme.of(context).colorScheme.onSurface;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Nivel ${r.nivel.numero}', style: t.titleMedium?.copyWith(color: sobre)),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(r.nivel.nombre, style: t.displaySmall?.copyWith(color: sobre)),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text('${r.nivel.xp} XP', style: t.headlineSmall?.copyWith(color: sobre)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        HileraVentanas(valor: r.nivel.fraccion, alto: 22),
                        const SizedBox(height: 10),
                        Text(
                          r.nivel.hasta == null
                              ? '¡Nivel máximo!'
                              : 'Te faltan ${r.nivel.faltan} XP para el siguiente nivel. '
                                    'Ganas 10 por cotización y 50 por cada una aprobada.',
                          style: t.bodyMedium?.copyWith(color: sobre),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _Cifra(
                        cifra: '${r.racha}',
                        texto: r.racha == 1 ? 'día seguido cotizando' : 'días seguidos cotizando',
                        color: Pintura.oxido.muro(b),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Cifra(
                        cifra: '${r.hoy.clamp(0, Metas.retoDiario)}/${Metas.retoDiario}',
                        texto: r.hoy >= Metas.retoDiario ? '¡Reto del día cumplido!' : 'cotizaciones del reto de hoy',
                        color: r.hoy >= Metas.retoDiario ? k.luz : Pintura.agua.muro(b),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: Text('Logros', style: t.headlineMedium)),
                  Text('${r.logrados} de ${r.logros.length}', style: t.titleLarge),
                ],
              ),
              const SizedBox(height: 10),
              HileraVentanas(
                key: const Key('logros_coleccion'),
                valor: r.logros.isEmpty ? 0 : r.logrados / r.logros.length,
                ventanas: r.logros.isEmpty ? 1 : r.logros.length,
                alto: 20,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  for (final rz in Rareza.values)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 13,
                          height: 13,
                          decoration: BoxDecoration(
                            color: pinturaRareza(rz).muro(b),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(rz.nombre, style: t.labelMedium),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 20),
              GridView.count(
                crossAxisCount: columnas,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 18,
                crossAxisSpacing: 12,
                childAspectRatio: 0.58,
                children: [for (final l in r.logros) _LogroCelda(l)],
              ),
              const SizedBox(height: 28),
              SeccionPremios(columnas: columnas),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pared chica con una cifra y su frase.
class _Cifra extends StatelessWidget {
  const _Cifra({required this.cifra, required this.texto, required this.color});
  final String cifra;
  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final tinta = AppPalette.tintaSobre(color);
    return Bloque(
      color: color,
      padding: const EdgeInsets.fromLTRB(18, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(cifra, style: t.displayMedium?.copyWith(color: tinta)),
          ),
          const SizedBox(height: 2),
          Text(texto, style: t.titleSmall?.copyWith(color: tinta, height: 1.2)),
        ],
      ),
    );
  }
}

/// Un logro es una ventana: se va llenando de luz con el avance.
class _LogroCelda extends StatelessWidget {
  const _LogroCelda(this.l);
  final Logro l;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final p = pinturaRareza(l.rareza);
    final b = Theme.of(context).brightness;
    return Column(
      key: Key('logro_${l.id}'),
      children: [
        VentanaAvance(
          valor: l.logrado ? 1 : l.fraccion.clamp(0.0, 0.94),
          icono: l.logrado ? iconoLogro(l.id) : Icons.lock_rounded,
          tam: 74,
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(l.titulo, textAlign: TextAlign.center, maxLines: 1, style: t.titleSmall),
        ),
        Expanded(
          child: Text(
            l.descripcion,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: t.bodySmall?.copyWith(color: c.onSurfaceVariant, height: 1.2, fontSize: 12),
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: p.muro(b), borderRadius: BorderRadius.circular(3)),
              ),
              const SizedBox(width: 5),
              Text(
                l.logrado
                    ? '${l.rareza.nombre}, ¡logrado!'
                    : '${l.rareza.nombre}, ${l.actual.clamp(0, l.objetivo)}/${l.objetivo}',
                style: t.labelSmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Nivel del cliente según sus puntos (Bronce, Plata, Oro, Diamante).
class NivelClienteTarjeta extends StatelessWidget {
  const NivelClienteTarjeta({super.key, required this.ganados});
  final int ganados;

  static const _pinturas = {
    'Bronce': Pintura.oxido,
    'Plata': Pintura.obsidiana,
    'Oro': Pintura.cempasuchil,
    'Diamante': Pintura.cielo,
  };

  @override
  Widget build(BuildContext context) {
    final n = NivelCliente.de(ganados);
    final t = Theme.of(context).textTheme;
    return Bloque(
      key: const Key('nivel_cliente'),
      pintura: _pinturas[n.nombre] ?? Pintura.bugambilia,
      radio: 30,
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
      child: Builder(
        builder: (context) {
          final sobre = Theme.of(context).colorScheme.onSurface;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Cliente ${n.nombre}', style: t.headlineLarge?.copyWith(color: sobre)),
              const SizedBox(height: 12),
              HileraVentanas(valor: n.fraccion, alto: 22),
              const SizedBox(height: 10),
              Text(
                n.siguiente == null
                    ? '¡Tienes el nivel más alto! Gracias por tu preferencia.'
                    : 'Te faltan ${n.faltan} puntos para ser cliente ${n.siguiente}.',
                style: t.bodyMedium?.copyWith(color: sobre),
              ),
            ],
          );
        },
      ),
    );
  }
}
