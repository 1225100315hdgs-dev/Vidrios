import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/avance.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/diseno.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/hoja.dart';
import '../../../core/widgets/primary_button.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../pagos/data/pagos_repositorio.dart';
import '../../pagos/domain/pago.dart';
import '../../portal/data/portal_repositorio.dart';
import '../data/seguimiento_repositorio.dart';
import '../domain/seguimiento.dart';

/// Color del canto según la etapa del trabajo.
Tono tonoEtapa(EtapaTrabajo e, Showroom k) => switch (e) {
  EtapaTrabajo.cotizado => k.neutro,
  EtapaTrabajo.aprobado || EtapaTrabajo.corte || EtapaTrabajo.instalacion => k.info,
  EtapaTrabajo.terminado => k.exito,
};

/// Qué tanto del canto está pintado en cada etapa.
double avanceEtapa(EtapaTrabajo e) => (e.index + 1) / EtapaTrabajo.values.length;

/// Seguimiento del trabajo: una hoja con sus cinco etapas, el canto que se va
/// llenando, el botón para avanzar y el aviso al cliente por WhatsApp. Va en
/// el detalle de la cotización.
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

  /// El cliente pasa por su trabajo: no hay instalación.
  bool get _recoger => ref.read(pagoProvider(p.id)).value?.entrega == Entrega.recoger;

  Future<void> _cambiar(EtapaTrabajo etapa, Seguimiento? actual) async {
    setState(() => _guardando = true);
    // Se toma antes: si sale de la pantalla mientras guarda, la página del
    // cliente también debe quedar al día.
    final portal = ref.read(portalRepositorioProvider);
    try {
      await ref.read(seguimientoRepositorioProvider).cambiarEtapa(p, etapa, actual);
      // La página del cliente (si tiene enlace) muestra la nueva etapa.
      portal.actualizarEtapa(p.id, etapa).ignore();
      if (!mounted) return;
      final avisar = await Avisos.confirmar(
        context,
        titulo: 'Trabajo ${etapa.nombre(recoger: _recoger).toLowerCase()}',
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
    Avisos.abrir(
      context,
      Contacto.whatsApp(
        p.clienteTelefono,
        mensaje: etapa.mensajeCliente(cliente: p.clienteNombre, folio: p.folio, negocio: negocio, recoger: _recoger),
      ),
    );
  }

  /// Al terminar: guía de cuidados y puntos del cliente.
  void _alTerminar() {
    final router = GoRouter.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              leading: IconoSuave(Iconos.fiesta),
              title: Text('¡Trabajo terminado!'),
              subtitle: Text('Cierra con buen servicio:'),
            ),
            ListTile(
              leading: const IconoSuave(Iconos.limpieza),
              title: const Text('Mandar guía de cuidados'),
              onTap: () {
                Navigator.pop(ctx);
                router.push(Rutas.cuidados);
              },
            ),
            if (p.clienteId.isNotEmpty)
              ListTile(
                leading: const IconoSuave(Iconos.estrella),
                title: const Text('Acreditar puntos al cliente'),
                onTap: () {
                  Navigator.pop(ctx);
                  router.push(Rutas.puntosCliente(p.clienteId));
                },
              ),
            ListTile(
              leading: const IconoSuave(Iconos.camara),
              title: const Text('Agregar a la galería (antes y después)'),
              onTap: () {
                Navigator.pop(ctx);
                router.push(Rutas.galeriaNuevo);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _elegirEtapa(Seguimiento? actual, EtapaTrabajo etapaActual) async {
    final recoger = _recoger;
    final elegida = await showModalBottomSheet<EtapaTrabajo>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text('Cambiar etapa'), subtitle: Text('Por si te equivocaste')),
            for (final e in EtapaTrabajo.guardables)
              ListTile(
                leading: IconoSuave(_icono(e)),
                title: Text(e.nombre(recoger: recoger)),
                trailing: e == etapaActual ? const Icon(Iconos.listo) : null,
                onTap: () => Navigator.pop(ctx, e),
              ),
          ],
        ),
      ),
    );
    if (elegida != null && elegida != etapaActual) await _cambiar(elegida, actual);
  }

  static IconData _icono(EtapaTrabajo e) => switch (e) {
    EtapaTrabajo.cotizado => Iconos.cotizacion,
    EtapaTrabajo.aprobado => Iconos.aprobado,
    EtapaTrabajo.corte => Iconos.corte,
    EtapaTrabajo.instalacion => Iconos.herramienta,
    EtapaTrabajo.terminado => Iconos.verificado,
  };

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(seguimientoProvider(p.id)).value;
    final etapa = LineaTrabajo.etapaDe(p, s);
    final siguiente = etapa.siguiente;
    final puede = !widget.soloLectura && LineaTrabajo.puedeAvanzar(p);
    // Si el cliente pasa a recoger, "En instalación" se ve como "Listo para recoger".
    final recoger = ref.watch(pagoProvider(p.id)).value?.entrega == Entrega.recoger;
    String nombre(EtapaTrabajo e) => e.nombre(recoger: recoger);
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    final aviso = widget.soloLectura
        ? (etapa == EtapaTrabajo.terminado
              ? '¡Tu trabajo está terminado! Gracias por tu confianza.'
              : recoger && etapa == EtapaTrabajo.instalacion
              ? '¡Ya puedes pasar a recoger tu trabajo!'
              : etapa == EtapaTrabajo.aprobado
              ? 'Aceptaste la cotización. Sigue el corte.'
              : 'Ahora: ${etapa.explica(recoger: recoger)}')
        : !puede
        ? (p.estado == EstadoPresupuesto.rechazado || p.estado == EstadoPresupuesto.cancelado
              ? 'Esta cotización no se aprobó.'
              : 'El seguimiento empieza cuando el cliente aprueba la cotización '
                    '(Cambiar estado › Aprobada).')
        : etapa.explica(recoger: recoger);

    return Seccion(
      key: const Key('seguimiento_trabajo'),
      titulo: widget.soloLectura ? 'Avance de tu trabajo' : 'Seguimiento del trabajo',
      accion: puede
          ? IconButton(
              tooltip: 'Cambiar etapa',
              onPressed: _guardando ? null : () => _elegirEtapa(s, etapa),
              icon: const Icon(Iconos.editar, size: 19),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Hoja(
            canto: tonoEtapa(etapa, k).canto,
            avance: avanceEtapa(etapa),
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(nombre(etapa), style: t.titleLarge)),
                    Text(
                      '${etapa.index + 1} de ${EtapaTrabajo.values.length}',
                      style: t.bodyMedium?.copyWith(color: k.tenue),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(aviso, style: t.bodySmall?.copyWith(color: k.tenue)),
                const SizedBox(height: 16),
                FilaPasos(
                  actual: etapa.index,
                  color: tonoEtapa(etapa, k).canto,
                  pasos: [
                    for (final e in EtapaTrabajo.values)
                      (
                        texto: recoger && e == EtapaTrabajo.instalacion ? 'Recoger' : _corto(e),
                        cuando: switch (LineaTrabajo.fechaDe(e, p, s)) {
                          final f? => Fechas.cercana(f),
                          _ => null,
                        },
                        llave: null,
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (puede) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (siguiente != null) ...[
                  Expanded(
                    child: PrimaryButton(
                      key: const Key('seguimiento_avanzar'),
                      onPressed: _guardando ? null : () => _cambiar(siguiente, s),
                      cargando: _guardando,
                      texto: 'Pasar a: ${nombre(siguiente)}',
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                BotonIcono(
                  icono: Iconos.mensaje,
                  tooltip: 'Avisar al cliente',
                  tamano: PrimaryButton.alto,
                  onPressed: () => _avisar(etapa),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static String _corto(EtapaTrabajo e) => switch (e) {
    EtapaTrabajo.cotizado => 'Cotizado',
    EtapaTrabajo.aprobado => 'Aprobado',
    EtapaTrabajo.corte => 'Corte',
    EtapaTrabajo.instalacion => 'Instalación',
    EtapaTrabajo.terminado => 'Listo',
  };
}
