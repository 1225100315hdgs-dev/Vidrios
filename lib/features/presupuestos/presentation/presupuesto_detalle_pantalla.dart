import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/calculos/calculadora_presupuesto.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/widgets/importe.dart';
import '../../../core/widgets/acciones.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/pieza.dart';
import '../../../core/widgets/velo_estado.dart';
import '../../pagos/presentation/pago_tarjetas.dart';
import '../../portal/presentation/con_cliente_card.dart';
import '../../trabajo/presentation/linea_trabajo.dart';
import '../data/presupuestos_repositorio.dart';
import '../domain/lista_corte.dart';
import '../domain/presupuesto.dart';
import '../domain/venta.dart';
import 'escena_cotizacion.dart';
import 'estado_chip.dart';
import 'fotos_medida.dart';
import 'recorrido_cotizacion.dart';
import '../../../core/widgets/hoja.dart';
import '../../../core/theme/showroom.dart';
import 'tarjeta_cotizacion.dart';

final _presupuestoProvider = StreamProvider.autoDispose.family<Presupuesto?, String>(
  (ref, id) => ref.watch(presupuestosRepositorioProvider).observar(id),
);
final _ventaProvider = StreamProvider.autoDispose.family<Venta?, String>(
  (ref, id) => ref.watch(presupuestosRepositorioProvider).ventaDe(id),
);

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
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
          children: [
            const TituloSeccion('Cambiar estado'),
            const SizedBox(height: 10),
            HojaFilas(
              hijos: [
                for (final e in opciones)
                  ListTile(
                    leading: Icon(EstadoChip.icono(e), color: PiezasCotizacion.tono(e, Showroom.of(ctx)).contenido),
                    title: Text(e.etiqueta),
                    subtitle: Text(switch (e) {
                      EstadoPresupuesto.borrador => 'Regresa a borrador para editarlo',
                      EstadoPresupuesto.pendiente => 'Finalizar, pendiente de enviar',
                      EstadoPresupuesto.enviado => 'Ya se la mandaste al cliente',
                      EstadoPresupuesto.aceptado => 'El cliente la aceptó',
                      EstadoPresupuesto.rechazado => 'El cliente la rechazó',
                      EstadoPresupuesto.cancelado => 'Ya no se va a hacer',
                      EstadoPresupuesto.vencido => 'Pasó su vigencia',
                    }),
                    onTap: () => Navigator.pop(ctx, e),
                  ),
              ],
            ),
          ],
        ),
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
                child: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(m.etiqueta)),
              ),
          ],
        ),
      );
      if (motivo == null || !context.mounted) return;
    } else if (nuevo == EstadoPresupuesto.cancelado) {
      if (!context.mounted) return;
      final ok = await Avisos.confirmar(
        context,
        titulo: 'Cancelar presupuesto',
        mensaje: '¿Cancelar ${p.folio}? No se puede deshacer.',
        aceptar: 'Cancelar presupuesto',
        destructivo: true,
      );
      if (!ok || !context.mounted) return;
    }
    try {
      await ref.read(presupuestosRepositorioProvider).cambiarEstado(p, nuevo, motivo: motivo);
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
        await ref.read(presupuestosRepositorioProvider).cambiarEstado(p, EstadoPresupuesto.borrador);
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
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const TituloSeccion('Lista de corte'),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.55),
              child: Hoja(
                child: SingleChildScrollView(
                  child: SelectableText(texto, style: const TextStyle(fontFamily: 'monospace', height: 1.4)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('lista_corte_compartir'),
              onPressed: () => SharePlus.instance.share(ShareParams(text: texto, subject: 'Lista de corte ${p.folio}')),
              icon: const Icon(Iconos.enviar),
              label: const Text('Mandar al taller'),
            ),
          ],
        ),
      ),
    );
  }

  /// Abre una cotización NUEVA con el mismo cliente y las mismas piezas, para
  /// cambiar el vidrio o las medidas. No se guarda nada hasta "Guardar".
  void _duplicar(BuildContext context, Presupuesto p) => context.push(Rutas.presupuestoCopia(p.id));

  Future<void> _convertir(BuildContext context, WidgetRef ref, Presupuesto p) async {
    final ok = await Avisos.confirmar(
      context,
      titulo: 'Convertir en venta',
      mensaje:
          'Se registrará una venta por ${Dinero.formatear(p.totalCentavos)} '
          'con el total congelado de ${p.folio}.',
      aceptar: 'Convertir',
    );
    if (!ok || !context.mounted) return;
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
    return ref
        .watch(_presupuestoProvider(presupuestoId))
        .when(
          loading: () => Scaffold(appBar: AppBar(), body: const ListaEsqueleto()),
          error: (e, _) => Scaffold(
            appBar: AppBar(),
            body: EstadoVacio(icono: Iconos.alerta, titulo: Fallo.mensajeDe(e)),
          ),
          data: (p) {
            if (p == null) {
              return Scaffold(
                appBar: AppBar(),
                body: const EstadoVacio(icono: Iconos.sinResultados, titulo: 'El presupuesto no existe'),
              );
            }
            final r = p.resultado;
            final efectivo = p.estadoEfectivo();
            final suya = sesion.esAdmin || p.creadoPor == sesion.uid;
            final puedeEditar = p.estado.editable && suya;
            final puedeEliminar = p.estado == EstadoPresupuesto.borrador && suya;
            final venta = ref.watch(_ventaProvider(p.id)).value;

            final t = Theme.of(context).textTheme;
            final k = Showroom.of(context);
            final aprobada = p.estado == EstadoPresupuesto.aceptado;
            Widget margen(Widget w, {double arriba = 28}) =>
                Padding(padding: EdgeInsets.fromLTRB(AppTheme.margen, arriba, AppTheme.margen, 0), child: w);
            final estado = SecondaryButton(
              onPressed: () => _cambiarEstado(context, ref, p),
              icono: Iconos.cambio,
              texto: 'Cambiar estado',
            );

            return Scaffold(
              extendBodyBehindAppBar: true,
              appBar: AppBar(
                backgroundColor: k.pagina.withValues(alpha: 0),
                centerTitle: true,
                title: Text(p.folio, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w500)),
                actions: [
                  if (puedeEliminar)
                    BotonIcono(
                      key: const Key('detalle_eliminar'),
                      tooltip: 'Eliminar borrador',
                      icono: Iconos.borrar,
                      onPressed: () => _eliminar(context, ref, p),
                    ),
                  if (puedeEditar)
                    BotonIcono(
                      key: const Key('detalle_editar'),
                      tooltip: 'Editar',
                      icono: Iconos.editar,
                      onPressed: () => _editar(context, ref, p),
                    ),
                  const SizedBox(width: 10),
                ],
              ),
              body: VeloEstado(
                desde: 30,
                child: ListView(
                  padding: Espacios.lista(context, const EdgeInsets.only(bottom: 28)),
                  children: [
                    EscenaCotizacion(p),
                    if (p.folioTemporal)
                      margen(
                        arriba: 18,
                        Nota(
                          'Folio temporal: se guardó sin conexión. El definitivo se asigna al reconectar.',
                          tono: k.advertencia,
                          icono: Iconos.sinNube,
                        ),
                      ),
                    // En qué va: el recorrido hasta la aprobación y, después,
                    // las etapas del taller.
                    if (aprobada)
                      margen(arriba: 20, SeguimientoTrabajo(presupuesto: p))
                    else
                      margen(
                        arriba: 20,
                        RecorridoCotizacion(key: const Key('recorrido_cotizacion'), estado: efectivo, pie: estado),
                      ),
                    if (aprobada)
                      margen(
                        arriba: 10,
                        Row(
                          children: [
                            Expanded(child: estado),
                            if (venta == null) ...[
                              const SizedBox(width: 10),
                              Expanded(
                                child: SecondaryButton(
                                  onPressed: () => _convertir(context, ref, p),
                                  icono: Iconos.bolsa,
                                  texto: 'Convertir en venta',
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    // Lo que más se hace con una cotización, con su nombre.
                    margen(
                      arriba: 12,
                      PanelAcciones(
                        columnas: 4,
                        hijos: [
                          _Accion(
                            icono: Iconos.pdf,
                            texto: 'Ver PDF',
                            pista: 'Vista previa y PDF',
                            onTap: () => context.push(Rutas.vistaPrevia(p.id)),
                          ),
                          _Accion(
                            key: const Key('detalle_duplicar'),
                            icono: Iconos.copiar,
                            texto: 'Otra igual',
                            pista: 'Otra cotización igual (cambiar vidrio o medidas)',
                            onTap: () => _duplicar(context, p),
                          ),
                          _Accion(
                            key: const Key('detalle_optimizar'),
                            icono: Iconos.mosaico,
                            texto: 'Hojas',
                            pista: 'Optimizar cortes (hojas de vidrio)',
                            onTap: () => context.push(Rutas.cortes(p.id)),
                          ),
                          _Accion(
                            key: const Key('detalle_lista_corte'),
                            icono: Iconos.corte,
                            texto: 'Taller',
                            pista: 'Lista de corte para el taller',
                            onTap: () => _listaCorte(context, p),
                          ),
                        ],
                      ),
                    ),
                    margen(
                      Seccion(
                        titulo: p.elementos.length == 1 ? '1 pieza' : '${p.elementos.length} piezas',
                        child: HojaFilas(
                          sangria: 92,
                          hijos: [
                            for (var i = 0; i < p.elementos.length && i < r.elementos.length; i++)
                              _FilaElemento(p: p, elemento: p.elementos[i], resultado: r.elementos[i]),
                          ],
                        ),
                      ),
                    ),
                    margen(
                      Seccion(
                        titulo: 'Totales',
                        enHoja: true,
                        padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            FilaImporte('Suma de elementos', Dinero.formatear(r.sumaElementos)),
                            for (final a in p.adicionales) FilaImporte(a.concepto, Dinero.formatear(a.montoCentavos)),
                            if (r.margen > 0) FilaImporte('Cargo adicional', Dinero.formatear(r.margen)),
                            if (r.descuento > 0) FilaImporte('Descuento', '− ${Dinero.formatear(r.descuento)}'),
                            if (p.parametros.aplicaIva) ...[
                              FilaImporte('Base', Dinero.formatear(r.baseGravable)),
                              FilaImporte('IVA ${Numero.corto(p.parametros.ivaPct)} %', Dinero.formatear(r.iva)),
                            ],
                            const Padding(padding: EdgeInsets.symmetric(vertical: 7), child: Divider()),
                            FilaImporte('Total', Dinero.formatear(r.total), resaltar: true),
                            Text(
                              'Los precios son una copia guardada al cotizar: no cambian '
                              'si se actualiza el catálogo.',
                              style: t.bodySmall?.copyWith(color: k.tenue),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (aprobada) margen(PagoAdminCard(presupuesto: p)),
                    // Todavía sin aprobar, aquí se explica cuándo empieza el
                    // trabajo.
                    if (!aprobada) margen(SeguimientoTrabajo(presupuesto: p)),
                    margen(ConClienteCard(presupuesto: p)),
                    margen(
                      Seccion(
                        titulo: 'Cliente',
                        child: Hoja(
                          padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  AvatarIniciales(p.clienteNombre, tamano: 44),
                                  const SizedBox(width: 13),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(p.clienteNombre, style: t.titleMedium),
                                        Text(p.clienteTelefono, style: t.bodySmall?.copyWith(color: k.tenue)),
                                      ],
                                    ),
                                  ),
                                  BotonIcono(
                                    icono: Iconos.telefono,
                                    tooltip: 'Llamar',
                                    onPressed: () => Avisos.abrir(context, Contacto.llamar(p.clienteTelefono)),
                                  ),
                                  const SizedBox(width: 2),
                                  BotonIcono(
                                    icono: Iconos.mensaje,
                                    tooltip: 'WhatsApp',
                                    onPressed: () => Avisos.abrir(context, Contacto.whatsApp(p.clienteTelefono)),
                                  ),
                                ],
                              ),
                              if (p.descripcion.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(0, 12, 6, 2),
                                  child: Text(p.descripcion, style: t.bodyMedium),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (p.fotosHoja.isNotEmpty)
                      margen(
                        Seccion(
                          titulo: 'Hoja de medidas del cliente',
                          enHoja: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Medidas que entregó el cliente el ${Fechas.corta(p.fecha)}. '
                                'Toca una foto para mostrarla en grande.',
                                style: t.bodySmall?.copyWith(color: k.tenue),
                              ),
                              const SizedBox(height: 12),
                              FotosMedida(
                                key: const Key('detalle_fotos_hoja'),
                                fotos: p.fotosHoja,
                                titulo: 'Hoja de medidas del cliente',
                              ),
                            ],
                          ),
                        ),
                      ),
                    margen(
                      Seccion(
                        titulo: 'Datos de la cotización',
                        enHoja: true,
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
                        child: Column(
                          children: [
                            FilaImporte('Fecha', Fechas.corta(p.fecha)),
                            FilaImporte(
                              'Vigente hasta',
                              Fechas.corta(p.vigenteHasta),
                              color: efectivo == EstadoPresupuesto.vencido ? k.peligro.contenido : null,
                            ),
                            FilaImporte('Elaboró', p.creadoPorNombre),
                            if (p.motivoRechazo != null) FilaImporte('Motivo de rechazo', p.motivoRechazo!.etiqueta),
                            if (venta != null)
                              FilaImporte(
                                'Venta ${venta.estado.etiqueta.toLowerCase()}',
                                Dinero.formatear(venta.totalCentavos),
                              ),
                          ],
                        ),
                      ),
                    ),
                    margen(
                      Seccion(
                        titulo: 'Historial de estados',
                        child: HojaFilas(
                          hijos: [
                            for (final h in p.historial.reversed)
                              ListTile(
                                leading: Icon(
                                  EstadoChip.icono(h.estado),
                                  color: PiezasCotizacion.tono(h.estado, k).contenido,
                                ),
                                title: Text(h.estado.etiqueta),
                                subtitle: Text(
                                  '${Fechas.conHora(h.fecha)}, ${h.usuarioNombre}'
                                  '${h.motivo != null ? ' (${h.motivo})' : ''}',
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
  }
}

/// Acción con su nombre debajo y una pista al dejarla presionada.
class _Accion extends StatelessWidget {
  const _Accion({super.key, required this.icono, required this.texto, required this.pista, required this.onTap});
  final IconData icono;
  final String texto;
  final String pista;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: pista,
    child: Accion(icono: icono, texto: texto, onTap: onTap),
  );
}

/// Una pieza: su muestra en 3D, medidas y precio.
class _FilaElemento extends StatelessWidget {
  const _FilaElemento({required this.p, required this.elemento, required this.resultado});
  final Presupuesto p;
  final ElementoPresupuesto elemento;
  final ResultadoElemento resultado;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    final e = elemento;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 10, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MuestraPieza(
                PiezasCotizacion.vano(
                  e.anchoCm,
                  e.altoCm,
                  p.tipoTrabajo,
                  nombre: '${e.nombre} ${e.materialNombre} ${e.tipoVidrio}',
                ),
                luz: k.tinta,
                ancho: 78,
                alto: 72,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: Text(e.nombre, style: t.titleSmall?.copyWith(fontSize: 15.5))),
                        const SizedBox(width: 10),
                        ImporteFila(
                          Dinero.formatear(resultado.subtotal),
                          estilo: t.titleSmall?.copyWith(fontSize: 15.5),
                        ),
                      ],
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${Numero.medida(e.anchoCm)} × ${Numero.medida(e.altoCm)} cm, '
                      '${e.cantidad} ${e.cantidad == 1 ? 'pieza' : 'piezas'}, ${Numero.area(resultado.areaTotalM2)}',
                      style: t.bodySmall,
                    ),
                    Text(
                      '${e.descripcionMaterial} a ${Dinero.formatear(e.precioM2Centavos)}/m²'
                      '${e.precioEspecial ? ' (precio especial)' : ''}',
                      style: t.bodySmall?.copyWith(color: k.tenue),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (e.fotos.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 0, 4),
              child: FotosMedida(fotos: e.fotos),
            ),
        ],
      ),
    );
  }
}
