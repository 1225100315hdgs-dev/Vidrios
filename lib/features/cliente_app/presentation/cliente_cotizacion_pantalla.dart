import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../../core/widgets/glass_card.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../documentos/data/pdf_presupuesto.dart';
import '../../firma/data/firma_repositorio.dart';
import '../../pagos/presentation/pago_tarjetas.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../presupuestos/presentation/estado_chip.dart';
import '../../trabajo/presentation/linea_trabajo.dart';
import '../data/cliente_app_repositorio.dart';
import '../../../core/widgets/moderno.dart';

/// Cotización vista por el cliente: la revisa, la acepta o rechaza, la firma,
/// descarga el PDF y sigue el avance del trabajo.
class ClienteCotizacionPantalla extends ConsumerStatefulWidget {
  const ClienteCotizacionPantalla({super.key, required this.presupuestoId});
  final String presupuestoId;

  @override
  ConsumerState<ClienteCotizacionPantalla> createState() => _ClienteCotizacionState();
}

class _ClienteCotizacionState extends ConsumerState<ClienteCotizacionPantalla> {
  bool _ocupado = false;

  Future<void> _aceptar(Presupuesto p) async {
    final ok = await Avisos.confirmar(
      context,
      titulo: 'Aceptar cotización',
      mensaje: 'Aceptas la cotización ${p.folio} por '
          '${Dinero.formatear(p.totalCentavos)}. La vidriería empezará tu trabajo.',
      aceptar: 'Aceptar',
    );
    if (!ok || !mounted) return;
    setState(() => _ocupado = true);
    try {
      await ref.read(presupuestosRepositorioProvider).cambiarEstado(p, EstadoPresupuesto.aceptado);
      if (!mounted) return;
      final firmar = await Avisos.confirmar(
        context,
        titulo: '¡Gracias!',
        mensaje: '¿Firmas de conformidad ahora? Tu firma aparece en el PDF. '
            'Después puedes pagar aquí mismo y elegir si pasas a recoger.',
        aceptar: 'Firmar',
      );
      if (firmar && mounted) context.push(Rutas.clienteFirma(p.id));
    } catch (e) {
      if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _rechazar(Presupuesto p) async {
    final motivo = await showDialog<MotivoRechazo>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('¿Por qué la rechazas?'),
        children: [
          for (final m in MotivoRechazo.values)
            SimpleDialogOption(
              key: Key('motivo_${m.valor}'),
              onPressed: () => Navigator.pop(ctx, m),
              child: Text(m.etiqueta),
            ),
        ],
      ),
    );
    if (motivo == null || !mounted) return;
    setState(() => _ocupado = true);
    try {
      await ref
          .read(presupuestosRepositorioProvider)
          .cambiarEstado(p, EstadoPresupuesto.rechazado, motivo: motivo);
      if (mounted) Avisos.snack(context, 'Le avisamos a la vidriería. ¡Gracias por responder!');
    } catch (e) {
      if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _pdf(Presupuesto p, FirmaCliente? firma) async {
    setState(() => _ocupado = true);
    try {
      final bytes = await PdfPresupuesto.generar(
        p,
        logoBase64: ref.read(configuracionActualProvider).logoBase64,
        firmaPng: firma?.png,
        firmante: firma?.nombre,
        fechaFirma: firma?.fecha,
      );
      await Printing.sharePdf(bytes: bytes, filename: PdfPresupuesto.nombreArchivo(p));
    } catch (e) {
      if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final config = ref.watch(configuracionActualProvider);
    final firma = ref.watch(firmaProvider(widget.presupuestoId)).value;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Cotización')),
      body: FondoCristal(
        child: SafeArea(
          child: ref.watch(presupuestoProvider(widget.presupuestoId)).when(
                loading: () => const ListaEsqueleto(),
                error: (e, _) =>
                    EstadoVacio(icono: Icons.cloud_off_rounded, titulo: Fallo.mensajeDe(e)),
                data: (p) {
                  if (p == null) {
                    return const EstadoVacio(
                        icono: Icons.search_off_rounded, titulo: 'Esta cotización ya no existe.');
                  }
                  final estado = p.estadoEfectivo();
                  final responder = ClienteAppRepositorio.esperaRespuesta(p);
                  return Center(
                      child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: ListView(
                    padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 8, 16, 32)),
                    children: [
                      EncabezadoHero(
                        icono: Icons.request_quote_rounded,
                        titulo: Dinero.formatear(p.totalCentavos),
                        subtitulo: 'Total de tu cotización · vigente hasta el ${Fechas.corta(p.vigenteHasta)}',
                      ),
                      const SizedBox(height: 12),
                      GlassCard(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Expanded(child: Text(p.folio, style: t.titleLarge)),
                            EstadoChip(estado),
                          ]),
                          const SizedBox(height: 4),
                          Text('Del ${Fechas.corta(p.fecha)} · vigente hasta el '
                              '${Fechas.corta(p.vigenteHasta)}',
                              style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
                          if (p.descripcion.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(p.descripcion),
                          ],
                          const Divider(height: 24),
                          for (final e in p.elementos)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('${e.cantidad} × ${e.nombre}', style: t.titleSmall),
                                Text(
                                  '${Numero.medida(e.anchoCm)} × ${Numero.medida(e.altoCm)} cm'
                                  '${e.descripcionMaterial.isEmpty ? '' : ' · ${e.descripcionMaterial}'}',
                                  style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                                ),
                              ]),
                            ),
                          for (final a in p.adicionales)
                            FilaImporte(a.concepto, Dinero.formatear(a.montoCentavos)),
                          const Divider(height: 20),
                          FilaImporte('Total', Dinero.formatear(p.totalCentavos), resaltar: true),
                          if (p.tiempoEntrega.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text('Tiempo de entrega: ${p.tiempoEntrega}', style: t.bodySmall),
                          ],
                          if (p.condiciones.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(p.condiciones,
                                style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
                          ],
                        ]),
                      ),
                      const SizedBox(height: 16),
                      if (responder) ...[
                        FilledButton.icon(
                          key: const Key('cliente_aceptar'),
                          onPressed: _ocupado ? null : () => _aceptar(p),
                          icon: const Icon(Icons.check_circle_rounded),
                          label: const Text('Aceptar cotización'),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          key: const Key('cliente_rechazar'),
                          onPressed: _ocupado ? null : () => _rechazar(p),
                          icon: const Icon(Icons.cancel_outlined),
                          label: const Text('Rechazar'),
                        ),
                      ] else if (estado == EstadoPresupuesto.vencido)
                        Text('Esta cotización ya venció. Pide a la vidriería una actualizada.',
                            textAlign: TextAlign.center,
                            style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant)),
                      if (p.estado == EstadoPresupuesto.aceptado) ...[
                        if (firma == null)
                          FilledButton.tonalIcon(
                            key: const Key('cliente_firmar'),
                            onPressed: () => context.push(Rutas.clienteFirma(p.id)),
                            icon: const Icon(Icons.draw_rounded),
                            label: const Text('Firmar de conformidad'),
                          )
                        else
                          ListTile(
                            leading: const IconoTintado(Icons.verified_rounded),
                            title: Text('Firmada por ${firma.nombre}'),
                            subtitle: firma.fecha == null
                                ? null
                                : Text(Fechas.conHora(firma.fecha!)),
                          ),
                        const SizedBox(height: 16),
                        PagoClienteCard(presupuesto: p),
                        const SizedBox(height: 16),
                        SeguimientoTrabajo(presupuesto: p, soloLectura: true),
                      ],
                      const SizedBox(height: 16),
                      Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
                        OutlinedButton.icon(
                          onPressed: _ocupado ? null : () => _pdf(p, firma),
                          icon: const Icon(Icons.picture_as_pdf_rounded),
                          label: const Text('Descargar PDF'),
                        ),
                        if (config.telefono.isNotEmpty)
                          OutlinedButton.icon(
                            onPressed: () => Contacto.whatsApp(config.telefono,
                                mensaje: 'Hola, tengo una duda sobre la cotización ${p.folio}.'),
                            icon: const Icon(Icons.chat_rounded),
                            label: const Text('Preguntar'),
                          ),
                      ]),
                    ],
                  )));
                },
              ),
        ),
      ),
    );
  }
}
