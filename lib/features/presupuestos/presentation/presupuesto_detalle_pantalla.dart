import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/moderno.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/comunes.dart';
import '../../pagos/presentation/pago_tarjetas.dart';
import '../../portal/presentation/con_cliente_card.dart';
import '../../trabajo/presentation/linea_trabajo.dart';
import '../data/presupuestos_repositorio.dart';
import '../domain/lista_corte.dart';
import '../domain/presupuesto.dart';
import '../domain/venta.dart';
import 'estado_chip.dart';
import 'fotos_medida.dart';
import 'recorrido_cotizacion.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/theme/cristal_theme.dart';

final _presupuestoProvider = StreamProvider.autoDispose.family<Presupuesto?, String>(
    (ref, id) => ref.watch(presupuestosRepositorioProvider).observar(id));
final _ventaProvider = StreamProvider.autoDispose.family<Venta?, String>(
    (ref, id) => ref.watch(presupuestosRepositorioProvider).ventaDe(id));

class PresupuestoDetallePantalla extends ConsumerWidget {
  const PresupuestoDetallePantalla({super.key, required this.presupuestoId});
  final String presupuestoId;

  Future<void> _cambiarEstado(BuildContext context, WidgetRef ref, Presupuesto p) async {
    final sesion = ref.read(sesionActualProvider);
    final opciones = p.estado.siguientes
        .where((e) => p.estado != EstadoPresupuesto.aceptado || sesion.esAdmin)
        .toList();
    if (opciones.isEmpty) {
      Avisos.snack(context, 'Este presupuesto ya no cambia de estado.');
      return;
    }
    final nuevo = await showModalBottomSheet<EstadoPresupuesto>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final e in opciones)
            ListTile(
              leading: EstadoChip(e),
              title: Text(switch (e) {
                EstadoPresupuesto.borrador => 'Regresar a borrador para editarlo',
                EstadoPresupuesto.pendiente => 'Finalizar (pendiente de enviar)',
                EstadoPresupuesto.enviado => 'Marcar como enviado al cliente',
                EstadoPresupuesto.aceptado => 'El cliente lo aceptó',
                EstadoPresupuesto.rechazado => 'El cliente lo rechazó',
                EstadoPresupuesto.cancelado => 'Cancelar',
                EstadoPresupuesto.vencido => 'Vencido',
              }),
              onTap: () => Navigator.pop(ctx, e),
            ),
        ]),
      ),
    );
    if (nuevo == null || !context.mounted) return;

    MotivoRechazo? motivo;
    if (nuevo == EstadoPresupuesto.rechazado) {
      motivo = await showDialog<MotivoRechazo>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: const Text('¿Por qué lo rechazó?'),
          children: [
            for (final m in MotivoRechazo.values)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, m),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(m.etiqueta),
                ),
              ),
          ],
        ),
      );
      if (motivo == null) return;
    } else if (nuevo == EstadoPresupuesto.cancelado) {
      if (!context.mounted) return;
      final ok = await Avisos.confirmar(context,
          titulo: 'Cancelar presupuesto',
          mensaje: '¿Cancelar ${p.folio}? No se puede deshacer.',
          aceptar: 'Cancelar presupuesto',
          destructivo: true);
      if (!ok) return;
    }
    try {
      await ref
          .read(presupuestosRepositorioProvider)
          .cambiarEstado(p, nuevo, motivo: motivo);
      if (context.mounted) Avisos.snack(context, 'Estado: ${nuevo.etiqueta}');
    } catch (e) {
      if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  /// Editar: un borrador se abre directo; una pendiente o enviada primero
  /// regresa a borrador (así queda registro en el historial).
  Future<void> _editar(BuildContext context, WidgetRef ref, Presupuesto p) async {
    if (p.estado != EstadoPresupuesto.borrador) {
      final ok = await Avisos.confirmar(
        context,
        titulo: 'Corregir ${p.folio}',
        mensaje: p.estado == EstadoPresupuesto.enviado
            ? 'Ya se la mandaste al cliente. Para corregirla regresa a borrador; '
                'al terminar vuelve a enviársela para que vea la versión nueva.'
            : 'Para corregirla regresa a borrador. Al terminar, finalízala de nuevo.',
        aceptar: 'Corregir',
      );
      if (!ok || !context.mounted) return;
      try {
        await ref
            .read(presupuestosRepositorioProvider)
            .cambiarEstado(p, EstadoPresupuesto.borrador);
      } catch (e) {
        if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
        return;
      }
    }
    if (context.mounted) await context.push(Rutas.presupuestoEditar(p.id));
  }

  /// Borra un borrador (las enviadas se cancelan, no se borran).
  Future<void> _eliminar(BuildContext context, WidgetRef ref, Presupuesto p) async {
    final ok = await Avisos.confirmar(
      context,
      titulo: 'Eliminar ${p.folio}',
      mensaje: 'Se borra esta cotización en borrador. No se puede deshacer.',
      aceptar: 'Eliminar',
      destructivo: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await ref.read(presupuestosRepositorioProvider).eliminarBorrador(p);
      if (!context.mounted) return;
      Avisos.snack(context, 'Cotización ${p.folio} eliminada');
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(Rutas.presupuestos);
      }
    } catch (e) {
      if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  /// Muestra la lista de corte y permite mandarla al taller (WhatsApp, etc.).
  Future<void> _listaCorte(BuildContext context, Presupuesto p) async {
    final texto = ListaCorte.texto(p);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Lista de corte', style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints:
                  BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.55),
              child: SingleChildScrollView(
                child: SelectableText(texto,
                    style: const TextStyle(fontFamily: 'monospace', height: 1.4)),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('lista_corte_compartir'),
              onPressed: () => SharePlus.instance
                  .share(ShareParams(text: texto, subject: 'Lista de corte ${p.folio}')),
              icon: const Icon(Icons.send_rounded),
              label: const Text('Mandar al taller'),
            ),
          ],
        ),
      ),
    );
  }

  /// Abre una cotización NUEVA con el mismo cliente y las mismas piezas, para
  /// cambiar el vidrio o las medidas. No se guarda nada hasta "Guardar".
  void _duplicar(BuildContext context, Presupuesto p) =>
      context.push(Rutas.presupuestoCopia(p.id));

  Future<void> _convertir(BuildContext context, WidgetRef ref, Presupuesto p) async {
    final ok = await Avisos.confirmar(context,
        titulo: 'Convertir en venta',
        mensaje: 'Se registrará una venta por ${Dinero.formatear(p.totalCentavos)} '
            'con el total congelado de ${p.folio}.',
        aceptar: 'Convertir');
    if (!ok) return;
    try {
      await ref.read(presupuestosRepositorioProvider).convertirEnVenta(p);
      if (context.mounted) Avisos.snack(context, 'Venta registrada');
    } catch (e) {
      if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sesion = ref.watch(sesionActualProvider);
    return ref.watch(_presupuestoProvider(presupuestoId)).when(
          loading: () => Scaffold(appBar: AppBar(), body: const ListaEsqueleto()),
          error: (e, _) => Scaffold(
              appBar: AppBar(),
              body: EstadoVacio(icono: Icons.error_outline, titulo: Fallo.mensajeDe(e))),
          data: (p) {
            if (p == null) {
              return Scaffold(
                  appBar: AppBar(),
                  body: const EstadoVacio(
                      icono: Icons.search_off, titulo: 'El presupuesto no existe'));
            }
            final r = p.resultado;
            final efectivo = p.estadoEfectivo();
            final suya = sesion.esAdmin || p.creadoPor == sesion.uid;
            final puedeEditar = p.estado.editable && suya;
            final puedeEliminar = p.estado == EstadoPresupuesto.borrador && suya;
            final venta = ref.watch(_ventaProvider(p.id)).value;

            return Scaffold(
              appBar: AppBar(
                title: Text(p.folio),
                actions: [
                  if (puedeEditar)
                    IconButton(
                      key: const Key('detalle_editar'),
                      tooltip: 'Editar',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _editar(context, ref, p),
                    ),
                  if (puedeEliminar)
                    IconButton(
                      key: const Key('detalle_eliminar'),
                      tooltip: 'Eliminar borrador',
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () => _eliminar(context, ref, p),
                    ),
                  IconButton(
                    key: const Key('detalle_duplicar'),
                    tooltip: 'Otra cotización igual (cambiar vidrio o medidas)',
                    icon: const Icon(Icons.copy_all_outlined),
                    onPressed: () => _duplicar(context, p),
                  ),
                  IconButton(
                    key: const Key('detalle_optimizar'),
                    tooltip: 'Optimizar cortes (hojas de vidrio)',
                    icon: const Icon(Icons.grid_view_rounded),
                    onPressed: () => context.push(Rutas.cortes(p.id)),
                  ),
                  IconButton(
                    key: const Key('detalle_lista_corte'),
                    tooltip: 'Lista de corte para el taller',
                    icon: const Icon(Icons.content_cut_rounded),
                    onPressed: () => _listaCorte(context, p),
                  ),
                  IconButton(
                    tooltip: 'Vista previa y PDF',
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    onPressed: () => context.push(Rutas.vistaPrevia(p.id)),
                  ),
                ],
              ),
              body: ListView(
                padding: Espacios.lista(context, const EdgeInsets.all(16)),
                children: [
                  if (p.folioTemporal)
                    Card(
                      color: Theme.of(context).colorScheme.tertiaryContainer,
                      child: const ListTile(
                        leading: const IconoTintado(Icons.cloud_upload_outlined),
                        title: Text('Folio temporal'),
                        subtitle: Text('Se guardó sin conexión. El folio '
                            'definitivo se asigna al reconectar.'),
                      ),
                    ),
                  GlassCard(
                    padding: EdgeInsets.zero,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      // Encabezado con degradado: total grande, estado y cliente.
                      Builder(builder: (context) {
                        final cs = Theme.of(context).colorScheme;
                        final sobre = cs.brightness == Brightness.dark ? cs.onSurface : cs.onPrimary;
                        final tt = Theme.of(context).textTheme;
                        return Container(
                          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: CristalTheme.of(context).encabezado),
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                          ),
                          child: Row(children: [
                            HeroSuave(
                              etiqueta: 'cotizacion_${p.id}',
                              child: AvatarIniciales(p.clienteNombre, tamano: 44),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(
                                  p.clienteNombre,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: tt.labelLarge?.copyWith(color: sobre.withValues(alpha: 0.9)),
                                ),
                                Text(
                                  Dinero.formatear(p.totalCentavos),
                                  style: tt.headlineMedium?.copyWith(color: sobre, fontWeight: FontWeight.w800),
                                ),
                              ]),
                            ),
                            EstadoChip(efectivo),
                          ]),
                        );
                      }),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        FilaImporte('Fecha', Fechas.corta(p.fecha)),
                        FilaImporte('Vigente hasta', Fechas.corta(p.vigenteHasta),
                            color: efectivo == EstadoPresupuesto.vencido
                                ? Theme.of(context).colorScheme.error
                                : null),
                        FilaImporte('Trabajo', p.tipoTrabajo.etiqueta),
                        FilaImporte('Elaboró', p.creadoPorNombre),
                        if (p.motivoRechazo != null)
                          FilaImporte('Motivo de rechazo', p.motivoRechazo!.etiqueta),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _cambiarEstado(context, ref, p),
                            icon: const Icon(Icons.swap_horiz),
                            label: const Text('Cambiar estado'),
                          ),
                        ),
                        if (p.estado == EstadoPresupuesto.aceptado) ...[
                          const SizedBox(height: 8),
                          if (venta == null)
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: () => _convertir(context, ref, p),
                                icon: const Icon(Icons.point_of_sale_outlined),
                                label: const Text('Convertir en venta'),
                              ),
                            )
                          else
                            FilaImporte('Venta',
                                '${venta.estado.etiqueta} · ${Dinero.formatear(venta.totalCentavos)}'),
                        ],
                        ]),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  GlassCard(
                    key: const Key('recorrido_cotizacion'),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                    child: RecorridoCotizacion(estado: efectivo),
                  ),
                  const SizedBox(height: 12),
                  SeguimientoTrabajo(presupuesto: p),
                  if (p.estado == EstadoPresupuesto.aceptado) ...[
                    const SizedBox(height: 12),
                    PagoAdminCard(presupuesto: p),
                  ],
                  const SizedBox(height: 12),
                  ConClienteCard(presupuesto: p),
                  const SizedBox(height: 12),
                  Seccion(
                    titulo: 'Cliente',
                    icono: Icons.person_rounded,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(p.clienteNombre,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text(p.clienteTelefono),
                      if (p.descripcion.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(p.descripcion),
                      ],
                      const SizedBox(height: 8),
                      Wrap(spacing: 8, children: [
                        OutlinedButton.icon(
                          onPressed: () => Contacto.llamar(p.clienteTelefono),
                          icon: const Icon(Icons.call_outlined),
                          label: const Text('Llamar'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => Contacto.whatsApp(p.clienteTelefono),
                          icon: const Icon(Icons.chat_outlined),
                          label: const Text('WhatsApp'),
                        ),
                      ]),
                    ]),
                  ),
                  if (p.fotosHoja.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Seccion(
                      titulo: 'Hoja de medidas del cliente',
                      icono: Icons.description_rounded,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Medidas que entregó el cliente el ${Fechas.corta(p.fecha)}. '
                            'Toca una foto para mostrarla en grande.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 8),
                          FotosMedida(
                            key: const Key('detalle_fotos_hoja'),
                            fotos: p.fotosHoja,
                            titulo: 'Hoja de medidas del cliente',
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Seccion(
                    titulo: 'Elementos',
                    icono: Icons.view_list_rounded,
                    child: Column(children: [
                      for (var i = 0; i < p.elementos.length && i < r.elementos.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${i + 1}. ${p.elementos[i].nombre}',
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text(
                              '${p.elementos[i].descripcionMaterial} · '
                              '${Numero.medida(p.elementos[i].anchoCm)} × ${Numero.medida(p.elementos[i].altoCm)} cm · '
                              '${p.elementos[i].cantidad} pza · ${Dinero.formatear(p.elementos[i].precioM2Centavos)}/m²'
                              '${p.elementos[i].precioEspecial ? ' (precio especial)' : ''}',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: Theme.of(context).colorScheme.onSurfaceVariant),
                            ),
                            FilaImporte(Numero.area(r.elementos[i].areaTotalM2),
                                Dinero.formatear(r.elementos[i].subtotal)),
                            if (p.elementos[i].fotos.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              FotosMedida(fotos: p.elementos[i].fotos),
                            ],
                          ]),
                        ),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  Seccion(
                    titulo: 'Totales',
                    icono: Icons.payments_rounded,
                    child: Column(children: [
                      FilaImporte('Suma de elementos', Dinero.formatear(r.sumaElementos)),
                      for (final a in p.adicionales)
                        FilaImporte(a.concepto, Dinero.formatear(a.montoCentavos)),
                      if (r.margen > 0) FilaImporte('Cargo adicional', Dinero.formatear(r.margen)),
                      if (r.descuento > 0)
                        FilaImporte('Descuento', '− ${Dinero.formatear(r.descuento)}'),
                      if (p.parametros.aplicaIva) ...[
                        FilaImporte('Base', Dinero.formatear(r.baseGravable)),
                        FilaImporte('IVA ${Numero.corto(p.parametros.ivaPct)}%',
                            Dinero.formatear(r.iva)),
                      ],
                      const Divider(),
                      FilaImporte('Total', Dinero.formatear(r.total), resaltar: true),
                      const SizedBox(height: 6),
                      const Text(
                        'Los precios son una copia guardada al cotizar: no cambian '
                        'si se actualiza el catálogo.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  Seccion(
                    titulo: 'Historial de estados',
                    icono: Icons.timeline_rounded,
                    child: Column(children: [
                      for (final h in p.historial.reversed)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: EstadoChip(h.estado),
                          title: Text(Fechas.conHora(h.fecha)),
                          subtitle: Text(
                              '${h.usuarioNombre}${h.motivo != null ? ' · ${h.motivo}' : ''}'),
                        ),
                    ]),
                  ),
                ],
              ),
            );
          },
        );
  }
}
