import 'dart:math' as math;

import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/rutas.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/acciones.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/avance.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/encabezado.dart';
import '../../../core/widgets/hoja.dart';
import '../../../core/widgets/importe.dart';
import '../../../core/widgets/medalla.dart';
import '../data/metas_provider.dart';
import '../domain/metas.dart';
import '../domain/premios.dart';
import 'premios_widgets.dart';

/// Lluvia de pedacitos de color encima de todo (no bloquea toques). Se quita sola.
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

  // Pedacitos de vidrio de varios colores.
  static final _colores = [
    for (final t in const [Tinte.cristal, Tinte.azul, Tinte.dorado, Tinte.rosa, Tinte.violeta])
      t.aplicar(const Color(0xFF35C48D)),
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

/// Dato corto con ícono (racha, nivel, reto).
class ChipMeta extends StatelessWidget {
  const ChipMeta({super.key, required this.icono, required this.texto});
  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 7, 13, 7),
      decoration: ShapeDecoration(color: k.relleno, shape: const StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 16),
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

/// En Inicio: lo que falta para la meta del mes, racha, nivel, reto del día y
/// el siguiente premio.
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
    final k = Showroom.of(context);
    final m = r.meta;
    final mes = Metas.nombreMes(DateTime.now());

    // Se celebra la primera vez que se ve la meta cumplida en el mes.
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

    return Hoja(
      key: const Key('meta_tarjeta'),
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 18),
      canto: m.definida ? k.vidrio : null,
      avance: m.fraccion,
      // Sin meta, tocar la tarjeta abre directo el cuadro para ponerla.
      onTap: () => m.definida ? context.push(Rutas.metas) : editarMeta(context, ref),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!m.definida) ...[
            Text('¿Cuánto quieres vender en $mes?', style: t.titleLarge),
            const SizedBox(height: 3),
            Text(
              'Ponte una meta: ves tu avance cada día y ganas premios al cumplirla.',
              style: t.bodySmall?.copyWith(color: k.tenue),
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
            Text(m.cumplida ? '¡Meta cumplida!' : 'Te faltan', style: t.bodySmall?.copyWith(color: k.tenue)),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Importe(m.cumplida ? m.vendidoCentavos : m.faltanCentavos, estilo: t.headlineLarge),
                  ),
                ),
                const SizedBox(width: 12),
                Text('${m.porcentaje} %', style: t.titleMedium),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              m.cumplida
                  ? 'Tu meta era de ${Dinero.formatear(m.metaCentavos)}. Lo que sigue ya es extra.'
                  : 'Para llegar a la meta de ${Dinero.formatear(m.metaCentavos)}: '
                        '${Dinero.formatear(m.porDiaCentavos)} por día.',
              style: t.bodySmall?.copyWith(color: k.tenue),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              ChipMeta(icono: Iconos.racha, texto: r.racha == 1 ? 'Racha 1 día' : 'Racha ${r.racha} días'),
              ChipMeta(icono: Iconos.insignia, texto: 'Nivel ${r.nivel.numero}, ${r.nivel.nombre}'),
              ChipMeta(icono: Iconos.rayo, texto: 'Reto ${r.hoy.clamp(0, Metas.retoDiario)}/${Metas.retoDiario} hoy'),
            ],
          ),
          if (premio != null) ...[
            const SizedBox(height: 14),
            Divider(color: k.linea),
            InkWell(
              key: const Key('meta_ver_premios'),
              onTap: () => context.push(Rutas.metas),
              child: Padding(padding: const EdgeInsets.only(top: 12), child: premio),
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
    final k = Showroom.of(context);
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
                style: t.bodySmall?.copyWith(color: k.tenue),
              ),
            ],
          ),
        ),
        Icon(Iconos.derecha, size: 18, color: k.tenue),
      ],
    );
  }
}

IconData iconoLogro(String id) => switch (id) {
  'primera' => Iconos.cohete,
  'reto' => Iconos.rayo,
  'diez' => Iconos.medidor,
  'venta' => Iconos.trato,
  'racha3' => Iconos.racha,
  'clientes' => Iconos.clientes,
  'racha7' => Iconos.racha,
  'cierres' => Iconos.trofeo,
  'meta' => Iconos.meta,
  'fieles' => Iconos.favoritoLleno,
  'ticket' => Iconos.gema,
  'mes20' => Iconos.agenda,
  'cierres25' => Iconos.estrellaLlena,
  'racha30' => Iconos.infinito,
  'cien' => Iconos.insignia,
  _ => Iconos.medalla,
};

/// Color del vidrio de cada rareza: qué tan difícil es el logro.
Tinte tinteRareza(Rareza r) => switch (r) {
  Rareza.comun => Tinte.cristal,
  Rareza.raro => Tinte.azul,
  Rareza.epico => Tinte.violeta,
  Rareza.legendario => Tinte.dorado,
};

/// Pantalla de metas: el avance del mes, nivel, racha, reto, logros (medallas
/// de vidrio) y premios.
class MetasPantalla extends ConsumerWidget {
  const MetasPantalla({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(resumenMetasProvider);
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    final m = r.meta;
    final mes = Metas.nombreMes(DateTime.now());
    final ancho = MediaQuery.sizeOf(context).width;
    final columnas = ancho >= 900 ? 5 : (ancho >= 600 ? 4 : 3);

    return Scaffold(
      appBar: AppBar(title: const Text('Metas y premios')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            key: const Key('metas_pantalla'),
            padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + MediaQuery.paddingOf(context).bottom),
            children: [
              // La meta del mes.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Meta de $mes', style: t.bodyMedium?.copyWith(color: k.tenue)),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(m.definida ? '${m.porcentaje} %' : 'Sin meta', style: t.displayLarge),
                              ),
                            ],
                          ),
                        ),
                        Medalla(icono: Iconos.meta, tam: 128, tinte: k.tinte, ganada: m.cumplida),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (m.definida) ...[
                      Avance(valor: m.fraccion, alto: 6),
                      const SizedBox(height: 14),
                      Text(
                        '${Dinero.formatear(m.vendidoCentavos)} de ${Dinero.formatear(m.metaCentavos)}',
                        style: t.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        m.cumplida
                            ? '¡La cumpliste! Todo lo que vendas ya es extra.'
                            : 'Te faltan ${Dinero.formatear(m.faltanCentavos)}: '
                                  '${Dinero.formatear(m.porDiaCentavos)} por día en los '
                                  '${m.diasRestantes} días que quedan.',
                        style: t.bodyMedium?.copyWith(color: k.tenue),
                      ),
                    ] else
                      Text(
                        'Ponte una meta de ventas para este mes y sigue tu avance.',
                        style: t.bodyMedium?.copyWith(color: k.tenue),
                      ),
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: m.definida
                          ? OutlinedButton(onPressed: () => editarMeta(context, ref), child: const Text('Cambiar meta'))
                          : FilledButton(onPressed: () => editarMeta(context, ref), child: const Text('Poner meta')),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Nivel del negocio.
              Hoja(
                canto: k.vidrio,
                avance: r.nivel.fraccion,
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Nivel ${r.nivel.numero}', style: t.bodySmall?.copyWith(color: k.tenue)),
                    Row(
                      children: [
                        Expanded(child: Text(r.nivel.nombre, style: t.headlineMedium)),
                        const SizedBox(width: 10),
                        Text('${r.nivel.xp} XP', style: t.titleMedium),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      r.nivel.hasta == null
                          ? '¡Nivel máximo!'
                          : 'Te faltan ${r.nivel.faltan} XP para el siguiente nivel. '
                                'Ganas 10 por cotización y 50 por cada una aprobada.',
                      style: t.bodySmall?.copyWith(color: k.tenue),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              HojaDatos([
                Dato('${r.racha}', r.racha == 1 ? 'Día seguido cotizando' : 'Días seguidos cotizando'),
                Dato(
                  '${r.hoy.clamp(0, Metas.retoDiario)}/${Metas.retoDiario}',
                  r.hoy >= Metas.retoDiario ? '¡Reto del día cumplido!' : 'Cotizaciones del reto de hoy',
                  color: r.hoy >= Metas.retoDiario ? k.exito.canto : null,
                ),
              ]),
              const SizedBox(height: 28),
              TituloSeccion(
                'Logros',
                accion: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text('${r.logrados} de ${r.logros.length}', style: t.bodyMedium?.copyWith(color: k.tenue)),
                ),
              ),
              const SizedBox(height: 10),
              Hoja(
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Avance(
                        key: const Key('logros_coleccion'),
                        valor: r.logros.isEmpty ? 0 : r.logrados / r.logros.length,
                      ),
                    ),
                    const SizedBox(height: 13),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Wrap(
                        spacing: 14,
                        runSpacing: 6,
                        children: [
                          for (final rz in Rareza.values)
                            EtiquetaEstado(rz.nombre, color: tinteRareza(rz).aplicar(k.vidrio), estilo: t.labelMedium),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    FilasDe(columnas: columnas, hueco: 4, hijos: [for (final l in r.logros) _LogroCelda(l)]),
                  ],
                ),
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

/// Un logro: su medalla de vidrio (apagada mientras no se gana, con su
/// avance), de qué se trata y su rareza.
class _LogroCelda extends StatelessWidget {
  const _LogroCelda(this.l);
  final Logro l;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    return Padding(
      key: Key('logro_${l.id}'),
      padding: const EdgeInsets.fromLTRB(2, 4, 2, 12),
      child: Column(
        children: [
          Medalla(
            icono: l.logrado ? iconoLogro(l.id) : Iconos.candado,
            tinte: tinteRareza(l.rareza),
            ganada: l.logrado,
            avance: l.fraccion.clamp(0.0, 0.94),
            tam: 82,
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              l.titulo,
              textAlign: TextAlign.center,
              maxLines: 1,
              style: t.titleSmall?.copyWith(fontSize: 13.5),
            ),
          ),
          const SizedBox(height: 1),
          Text(
            l.descripcion,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: t.bodySmall?.copyWith(color: k.tenue, height: 1.25, fontSize: 11.5),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              l.logrado
                  ? '${l.rareza.nombre}, ¡logrado!'
                  : '${l.rareza.nombre}, ${l.actual.clamp(0, l.objetivo)}/${l.objetivo}',
              style: t.labelSmall?.copyWith(color: l.logrado ? k.tinta : k.tenue),
            ),
          ),
        ],
      ),
    );
  }
}

/// Nivel del cliente según sus puntos (Bronce, Plata, Oro, Diamante).
class NivelClienteTarjeta extends StatelessWidget {
  const NivelClienteTarjeta({super.key, required this.ganados});
  final int ganados;

  static const _tintes = {'Bronce': Tinte.ambar, 'Plata': Tinte.humo, 'Oro': Tinte.dorado, 'Diamante': Tinte.azul};

  @override
  Widget build(BuildContext context) {
    final n = NivelCliente.de(ganados);
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    return Hoja(
      key: const Key('nivel_cliente'),
      canto: k.vidrio,
      avance: n.fraccion,
      padding: const EdgeInsets.fromLTRB(18, 10, 10, 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cliente ${n.nombre}', style: t.titleLarge),
                const SizedBox(height: 2),
                Text(
                  n.siguiente == null
                      ? '¡Tienes el nivel más alto! Gracias por tu preferencia.'
                      : 'Te faltan ${n.faltan} puntos para ser cliente ${n.siguiente}.',
                  style: t.bodySmall?.copyWith(color: k.tenue),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Medalla(icono: Iconos.gema, tinte: _tintes[n.nombre] ?? Tinte.cristal, tam: 78),
        ],
      ),
    );
  }
}
