import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/diseno.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fachada.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../pagos/data/pagos_repositorio.dart';
import '../../pagos/domain/pago.dart';
import '../../portal/data/portal_repositorio.dart';
import '../data/seguimiento_repositorio.dart';
import '../domain/seguimiento.dart';

/// Luz de las ventanas según la etapa del trabajo: del hueco en la pared a
/// la ventana puesta y encendida.
LuzVentana luzEtapa(EtapaTrabajo e) => switch (e) {
  EtapaTrabajo.cotizado || EtapaTrabajo.aprobado => LuzVentana.trazo,
  EtapaTrabajo.corte => LuzVentana.apagada,
  EtapaTrabajo.instalacion => LuzVentana.media,
  EtapaTrabajo.terminado => LuzVentana.encendida,
};

/// Seguimiento del trabajo: cinco ventanas, una por etapa, que se van
/// encendiendo; botón para avanzar y aviso al cliente por WhatsApp. Va en el
/// detalle de la cotización.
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
          mensaje:
              '¿Abres el inventario para descontar las hojas y perfiles que se usan? '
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
    Contacto.whatsApp(
      p.clienteTelefono,
      mensaje: etapa.mensajeCliente(cliente: p.clienteNombre, folio: p.folio, negocio: negocio),
    );
  }

  /// Al terminar: guía de cuidados y puntos del cliente.
  void _alTerminar() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              leading: const IconoAzulejo(Icons.celebration_rounded),
              title: Text('¡Trabajo terminado!'),
              subtitle: Text('Cierra con buen servicio:'),
            ),
            ListTile(
              leading: const IconoAzulejo(Icons.cleaning_services_rounded),
              title: const Text('Mandar guía de cuidados'),
              onTap: () {
                Navigator.pop(ctx);
                context.push(Rutas.cuidados);
              },
            ),
            if (p.clienteId.isNotEmpty)
              ListTile(
                leading: const IconoAzulejo(Icons.stars_rounded),
                title: const Text('Acreditar puntos al cliente'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push(Rutas.puntosCliente(p.clienteId));
                },
              ),
            ListTile(
              leading: const IconoAzulejo(Icons.add_a_photo_rounded),
              title: const Text('Agregar a la galería (antes y después)'),
              onTap: () {
                Navigator.pop(ctx);
                context.push(Rutas.galeriaNuevo);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _elegirEtapa(Seguimiento? actual, EtapaTrabajo etapaActual) async {
    final elegida = await showModalBottomSheet<EtapaTrabajo>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              contentPadding: EdgeInsets.symmetric(horizontal: 22),
              title: Text('Cambiar etapa'),
              subtitle: Text('Por si te equivocaste'),
            ),
            for (final e in EtapaTrabajo.guardables)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 22),
                leading: IconoAzulejo(_icono(e)),
                title: Text(e.etiqueta),
                trailing: e == etapaActual ? const Icon(Icons.check_rounded) : null,
                onTap: () => Navigator.pop(ctx, e),
              ),
          ],
        ),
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
    String nombre(EtapaTrabajo e) => recoger && e == EtapaTrabajo.instalacion ? Entrega.recoger.etapaFinal : e.etiqueta;
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;

    return Seccion(
      key: const Key('seguimiento_trabajo'),
      titulo: widget.soloLectura ? 'Avance de tu trabajo' : 'Seguimiento del trabajo',
      accion: puede
          ? IconButton(
              tooltip: 'Cambiar etapa',
              onPressed: _guardando ? null : () => _elegirEtapa(s, etapa),
              icon: const Icon(Icons.edit_note_rounded),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 6),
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
                  : etapa == EtapaTrabajo.aprobado
                  ? 'Aceptaste la cotización. Sigue el corte.'
                  : 'Ahora: ${etapa.descripcion}',
              style: t.titleSmall,
            )
          else if (!puede)
            Text(
              p.estado == EstadoPresupuesto.rechazado || p.estado == EstadoPresupuesto.cancelado
                  ? 'Esta cotización no se aprobó.'
                  : 'El seguimiento empieza cuando el cliente aprueba la cotización '
                        '(Cambiar estado › Aprobada).',
              style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
            )
          else ...[
            if (siguiente != null)
              FilledButton.icon(
                key: const Key('seguimiento_avanzar'),
                onPressed: _guardando ? null : () => _cambiar(siguiente, s),
                icon: _guardando
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : Icon(_icono(siguiente)),
                label: Text('Pasar a: ${nombre(siguiente)}'),
              ),
            TextButton.icon(
              onPressed: () => _avisar(etapa),
              icon: const Icon(Icons.chat_rounded),
              label: const Text('Avisar al cliente'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Un paso de la línea de tiempo: su ventana (encendida si ya pasó) y la
/// línea que baja a la siguiente.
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

  static const double _tam = 46;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    // Sin IntrinsicHeight: la línea va detrás (Positioned) y toma la altura
    // del texto de la etapa, sin medir intrínsecos.
    return Stack(
      children: [
        if (!ultimo)
          Positioned(
            left: _tam / 2 - 2,
            top: _tam,
            bottom: 0,
            width: 4,
            child: ColoredBox(
              color: c.outlineVariant,
              child: Align(
                alignment: Alignment.topCenter,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: hecho && !actual ? 1 : 0),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeInOutCubic,
                  builder: (_, v, _) => FractionallySizedBox(
                    heightFactor: v,
                    widthFactor: 1,
                    child: ColoredBox(color: c.onSurface),
                  ),
                ),
              ),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            VentanaMarca(
              tam: _tam,
              encendida: hecho,
              marco: hecho ? c.onSurface : c.outlineVariant,
              fondo: hecho ? null : c.surface,
              child: Icon(icono, size: 22, color: hecho ? null : c.outline),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: actual ? 2 : 11, bottom: ultimo ? 6 : 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            etiqueta,
                            style: actual
                                ? t.titleLarge
                                : t.titleSmall?.copyWith(
                                    color: hecho ? null : c.onSurfaceVariant,
                                    fontWeight: hecho ? FontWeight.w600 : FontWeight.w500,
                                  ),
                          ),
                        ),
                        if (fecha != null && hecho)
                          Text(Fechas.corta(fecha!), style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
                      ],
                    ),
                    if (actual) Text(etapa.descripcion, style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
