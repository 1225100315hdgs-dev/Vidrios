import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/diseno.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/glass_card.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../pagos/data/pagos_repositorio.dart';
import '../../pagos/domain/pago.dart';
import '../../portal/data/portal_repositorio.dart';
import '../data/seguimiento_repositorio.dart';
import '../domain/seguimiento.dart';

/// Seguimiento del trabajo estilo "pedido a domicilio": línea de tiempo
/// animada con las 5 etapas, botón para avanzar y aviso al cliente por
/// WhatsApp. Va en el detalle de la cotización.
class SeguimientoTrabajo extends ConsumerStatefulWidget {
  const SeguimientoTrabajo({super.key, required this.presupuesto, this.soloLectura = false});
  final Presupuesto presupuesto;

  /// Para el cliente: ve la línea de tiempo pero no cambia etapas ni avisa.
  final bool soloLectura;

  @override
  ConsumerState<SeguimientoTrabajo> createState() => _SeguimientoTrabajoState();
}

class _SeguimientoTrabajoState extends ConsumerState<SeguimientoTrabajo> {
  bool _guardando = false;

  Presupuesto get p => widget.presupuesto;

  Future<void> _cambiar(EtapaTrabajo etapa, Seguimiento? actual) async {
    setState(() => _guardando = true);
    try {
      await ref.read(seguimientoRepositorioProvider).cambiarEtapa(p, etapa, actual);
      // La página del cliente (si tiene enlace) muestra la nueva etapa.
      ref.read(portalRepositorioProvider).actualizarEtapa(p.id, etapa).ignore();
      if (!mounted) return;
      final avisar = await Avisos.confirmar(
        context,
        titulo: 'Trabajo ${etapa.etiqueta.toLowerCase()}',
        mensaje: '¿Le avisas a ${p.clienteNombre} por WhatsApp?',
        aceptar: 'Avisar',
      );
      if (avisar && mounted) _avisar(etapa);
      if (etapa == EtapaTrabajo.terminado && mounted) _alTerminar();
      if (etapa == EtapaTrabajo.corte && mounted) {
        final descontar = await Avisos.confirmar(
          context,
          titulo: 'Material para el corte',
          mensaje: '¿Abres el inventario para descontar las hojas y perfiles que se usan? '
              'También puedes ver el plan de corte.',
          aceptar: 'Abrir inventario',
        );
        if (descontar && mounted) context.push(Rutas.inventario);
      }
    } catch (e) {
      if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  void _avisar(EtapaTrabajo etapa) {
    final negocio = ref.read(configuracionActualProvider).nombre;
    Contacto.whatsApp(p.clienteTelefono,
        mensaje: etapa.mensajeCliente(cliente: p.clienteNombre, folio: p.folio, negocio: negocio));
  }

  /// Al terminar: guía de cuidados y puntos del cliente.
  void _alTerminar() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const ListTile(
            leading: const IconoTintado(Icons.celebration_rounded),
            title: Text('¡Trabajo terminado!'),
            subtitle: Text('Cierra con buen servicio:'),
          ),
          ListTile(
            leading: const IconoTintado(Icons.cleaning_services_rounded),
            title: const Text('Mandar guía de cuidados'),
            onTap: () {
              Navigator.pop(ctx);
              context.push(Rutas.cuidados);
            },
          ),
          if (p.clienteId.isNotEmpty)
            ListTile(
              leading: const IconoTintado(Icons.stars_rounded),
              title: const Text('Acreditar puntos al cliente'),
              onTap: () {
                Navigator.pop(ctx);
                context.push(Rutas.puntosCliente(p.clienteId));
              },
            ),
          ListTile(
            leading: const IconoTintado(Icons.add_a_photo_rounded),
            title: const Text('Agregar a la galería (antes y después)'),
            onTap: () {
              Navigator.pop(ctx);
              context.push(Rutas.galeriaNuevo);
            },
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }

  Future<void> _elegirEtapa(Seguimiento? actual, EtapaTrabajo etapaActual) async {
    final elegida = await showModalBottomSheet<EtapaTrabajo>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const ListTile(title: Text('Cambiar etapa'), subtitle: Text('Por si te equivocaste')),
          for (final e in EtapaTrabajo.guardables)
            ListTile(
              leading: Icon(_icono(e)),
              title: Text(e.etiqueta),
              trailing: e == etapaActual ? const Icon(Icons.check_rounded) : null,
              onTap: () => Navigator.pop(ctx, e),
            ),
        ]),
      ),
    );
    if (elegida != null && elegida != etapaActual) await _cambiar(elegida, actual);
  }

  static IconData _icono(EtapaTrabajo e) => switch (e) {
        EtapaTrabajo.cotizado => Icons.request_quote_rounded,
        EtapaTrabajo.aprobado => Icons.thumb_up_alt_rounded,
        EtapaTrabajo.corte => Icons.content_cut_rounded,
        EtapaTrabajo.instalacion => Icons.handyman_rounded,
        EtapaTrabajo.terminado => Icons.verified_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(seguimientoProvider(p.id)).value;
    final etapa = LineaTrabajo.etapaDe(p, s);
    final siguiente = etapa.siguiente;
    final puede = !widget.soloLectura && LineaTrabajo.puedeAvanzar(p);
    // Si el cliente pasa a recoger, "En instalación" se ve como "Listo para recoger".
    final recoger = ref.watch(pagoProvider(p.id)).value?.entrega == Entrega.recoger;
    String nombre(EtapaTrabajo e) =>
        recoger && e == EtapaTrabajo.instalacion ? Entrega.recoger.etapaFinal : e.etiqueta;
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;

    return GlassCard(
      key: const Key('seguimiento_trabajo'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
              child: Text(widget.soloLectura ? 'Avance de tu trabajo' : 'Seguimiento del trabajo',
                  style: t.titleMedium)),
          if (puede)
            IconButton(
              tooltip: 'Cambiar etapa',
              onPressed: _guardando ? null : () => _elegirEtapa(s, etapa),
              icon: const Icon(Icons.edit_note_rounded),
            ),
        ]),
        const SizedBox(height: 8),
        for (final e in EtapaTrabajo.values)
          _PasoLinea(
            etapa: e,
            etiqueta: nombre(e),
            icono: _icono(e),
            hecho: e.index <= etapa.index,
            actual: e == etapa,
            ultimo: e == EtapaTrabajo.terminado,
            fecha: LineaTrabajo.fechaDe(e, p, s),
          ),
        const SizedBox(height: 8),
        if (widget.soloLectura)
          Text(
            etapa == EtapaTrabajo.terminado
                ? '¡Tu trabajo está terminado! Gracias por tu confianza.'
                : recoger && etapa == EtapaTrabajo.instalacion
                    ? '¡Ya puedes pasar a recoger tu trabajo!'
                    : 'Ahora: ${etapa.descripcion}',
            style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
          )
        else if (!puede)
          Text(
            p.estado == EstadoPresupuesto.rechazado || p.estado == EstadoPresupuesto.cancelado
                ? 'Esta cotización no se aprobó.'
                : 'El seguimiento empieza cuando el cliente aprueba la cotización '
                    '(Cambiar estado › Aprobada).',
            style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
          )
        else ...[
          if (siguiente != null)
            FilledButton.icon(
              key: const Key('seguimiento_avanzar'),
              onPressed: _guardando ? null : () => _cambiar(siguiente, s),
              icon: _guardando
                  ? const SizedBox(
                      width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : Icon(_icono(siguiente)),
              label: Text('Pasar a: ${nombre(siguiente)}'),
            ),
          TextButton.icon(
            onPressed: () => _avisar(etapa),
            icon: const Icon(Icons.chat_rounded),
            label: const Text('Avisar al cliente'),
          ),
        ],
      ]),
    );
  }
}

/// Un paso de la línea de tiempo: punto con ícono, línea que se "llena"
/// animada y un pulso suave en la etapa actual.
class _PasoLinea extends StatelessWidget {
  const _PasoLinea({
    required this.etapa,
    required this.etiqueta,
    required this.icono,
    required this.hecho,
    required this.actual,
    required this.ultimo,
    this.fecha,
  });

  final EtapaTrabajo etapa;
  final String etiqueta;
  final IconData icono;
  final bool hecho;
  final bool actual;
  final bool ultimo;
  final DateTime? fecha;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final k = CristalTheme.of(context);
    final t = Theme.of(context).textTheme;
    final sobre = c.brightness == Brightness.dark ? c.onSurface : c.onPrimary;
    final punto = AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: hecho ? LinearGradient(colors: k.encabezado) : null,
        color: hecho ? null : c.surfaceContainerHighest,
        border: Border.all(color: hecho ? Colors.transparent : c.outlineVariant),
      ),
      child: Icon(icono, size: 18, color: hecho ? sobre : c.onSurfaceVariant),
    );
    // Sin IntrinsicHeight: la línea va detrás (Positioned) y toma la altura
    // del texto de la etapa, sin medir intrínsecos.
    return Stack(children: [
      if (!ultimo)
        Positioned(
          left: 16.5,
          top: 38,
          bottom: 2,
          width: 3,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
            child: Align(
              alignment: Alignment.topCenter,
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: hecho && !actual ? 1 : 0),
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeInOutCubic,
                builder: (_, v, _) => FractionallySizedBox(
                  heightFactor: v,
                  widthFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: k.encabezado,
                      ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: 36,
          child: actual && AnimacionesContinuas.en(context) ? _Pulso(child: punto) : punto,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: 6, bottom: ultimo ? 0 : 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(etiqueta,
                      style: (actual ? t.titleSmall : t.bodyLarge)?.copyWith(
                          color: hecho ? null : c.onSurfaceVariant,
                          fontWeight: actual ? FontWeight.w700 : null)),
                ),
                if (fecha != null && hecho)
                  Text(Fechas.corta(fecha!),
                      style: t.labelSmall?.copyWith(color: c.onSurfaceVariant)),
              ]),
              if (actual)
                Text(etapa.descripcion,
                    style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
            ]),
          ),
        ),
      ]),
    ]);
  }
}

/// Pulso suave alrededor de la etapa actual.
class _Pulso extends StatefulWidget {
  const _Pulso({required this.child});
  final Widget child;

  @override
  State<_Pulso> createState() => _PulsoState();
}

class _PulsoState extends State<_Pulso> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
        ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (_, hijo) => DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.45 * (1 - _c.value)),
              blurRadius: 4,
              spreadRadius: 10 * _c.value,
            ),
          ],
        ),
        child: hijo,
      ),
    );
  }
}
