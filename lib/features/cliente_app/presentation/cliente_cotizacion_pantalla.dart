import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../../presupuestos/presentation/portada_cotizacion.dart';
import '../../presupuestos/presentation/casa_cotizacion.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/theme/fachada_theme.dart';
import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../documentos/data/pdf_presupuesto.dart';
import '../../firma/data/firma_repositorio.dart';
import '../../pagos/presentation/pago_tarjetas.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../trabajo/presentation/linea_trabajo.dart';
import '../data/cliente_app_repositorio.dart';
import '../../../core/widgets/portada.dart';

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
      mensaje:
          'Aceptas la cotización ${p.folio} por '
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
        mensaje:
            '¿Firmas de conformidad ahora? Tu firma aparece en el PDF. '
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
      await ref.read(presupuestosRepositorioProvider).cambiarEstado(p, EstadoPresupuesto.rechazado, motivo: motivo);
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

    final asincrono = ref.watch(presupuestoProvider(widget.presupuestoId));
    final p = asincrono.value;
    if (p == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Cotización')),
        body: asincrono.when(
          loading: () => const ListaEsqueleto(),
          error: (e, _) => EstadoVacio(icono: Icons.cloud_off_rounded, titulo: Fallo.mensajeDe(e)),
          data: (_) => const EstadoVacio(icono: Icons.search_off_rounded, titulo: 'Esta cotización ya no existe.'),
        ),
      );
    }
    final estado = p.estadoEfectivo();
    final responder = ClienteAppRepositorio.esperaRespuesta(p);
    final pintura = CasaCotizacion.deFolio(p);
    Widget margen(Widget w, {double arriba = 32}) => Padding(padding: EdgeInsets.fromLTRB(20, arriba, 20, 0), child: w);

    return Scaffold(
      appBar: BarraMuro(pintura: pintura, titulo: p.folio),
      body: FondoApp(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            // Una sola columna (sin lista perezosa): al avisar un pago se regresa
            // a su tarjeta aunque haya quedado arriba.
            child: SingleChildScrollView(
              padding: Espacios.lista(context, const EdgeInsets.only(bottom: 32)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Al aceptar, las ventanas se encienden una por una.
                  PortadaCotizacion(
                    p,
                    pintura: pintura,
                    titulo: 'Tu cotización',
                    pie: responder
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              PrimaryButton(
                                key: const Key('cliente_aceptar'),
                                enBarra: true,
                                onPressed: _ocupado ? null : () => _aceptar(p),
                                icono: Icons.check_rounded,
                                texto: 'Aceptar cotización',
                              ),
                              const SizedBox(height: 4),
                              TextButton(
                                key: const Key('cliente_rechazar'),
                                onPressed: _ocupado ? null : () => _rechazar(p),
                                child: const Text('Rechazar'),
                              ),
                            ],
                          )
                        : null,
                  ),
                  if (estado == EstadoPresupuesto.vencido)
                    margen(
                      Nota(
                        'Esta cotización ya venció. Pide a la vidriería una actualizada.',
                        tono: FachadaTheme.of(context).advertencia,
                        icono: Icons.event_busy_rounded,
                      ),
                      arriba: 18,
                    ),
                  if (p.estado == EstadoPresupuesto.aceptado) ...[
                    if (firma == null)
                      margen(
                        SecondaryButton(
                          key: const Key('cliente_firmar'),
                          onPressed: () => context.push(Rutas.clienteFirma(p.id)),
                          icono: Icons.draw_rounded,
                          texto: 'Firmar de conformidad',
                        ),
                        arriba: 20,
                      )
                    else
                      margen(
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const IconoAzulejo(Icons.verified_rounded),
                          title: Text('Firmada por ${firma.nombre}'),
                          subtitle: firma.fecha == null ? null : Text(Fechas.conHora(firma.fecha!)),
                        ),
                        arriba: 14,
                      ),
                    margen(PagoClienteCard(presupuesto: p), arriba: 26),
                    margen(SeguimientoTrabajo(presupuesto: p, soloLectura: true)),
                  ],
                  margen(
                    Seccion(
                      titulo: 'Qué incluye',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (p.descripcion.isNotEmpty) ...[
                            Text(p.descripcion, style: t.bodyLarge),
                            const SizedBox(height: 14),
                          ],
                          for (final e in p.elementos)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Row(
                                children: [
                                  MuroPieza(
                                    ancho: 72,
                                    alto: 72,
                                    radio: 18,
                                    pintura: pintura,
                                    estado: CasaCotizacion.luz(estado),
                                    vanos: [
                                      CasaCotizacion.vano(
                                        e.anchoCm,
                                        e.altoCm,
                                        p.tipoTrabajo,
                                        nombre: '${e.nombre} ${e.materialNombre}',
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('${e.cantidad} × ${e.nombre}', style: t.titleMedium),
                                        Text(
                                          '${Numero.medida(e.anchoCm)} × ${Numero.medida(e.altoCm)} cm'
                                          '${e.descripcionMaterial.isEmpty ? '' : ', ${e.descripcionMaterial}'}',
                                          style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          for (final a in p.adicionales) FilaImporte(a.concepto, Dinero.formatear(a.montoCentavos)),
                          FilaImporte('Total', Dinero.formatear(p.totalCentavos), resaltar: true),
                        ],
                      ),
                    ),
                  ),
                  margen(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Del ${Fechas.corta(p.fecha)}, vigente hasta el ${Fechas.corta(p.vigenteHasta)}.',
                          style: t.bodyMedium,
                        ),
                        if (p.tiempoEntrega.isNotEmpty)
                          Text('Tiempo de entrega: ${p.tiempoEntrega}', style: t.bodyMedium),
                        if (p.condiciones.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(p.condiciones, style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
                        ],
                      ],
                    ),
                    arriba: 18,
                  ),
                  margen(
                    Row(
                      children: [
                        Expanded(
                          child: SecondaryButton(
                            onPressed: _ocupado ? null : () => _pdf(p, firma),
                            icono: Icons.picture_as_pdf_rounded,
                            texto: 'PDF',
                          ),
                        ),
                        if (config.telefono.isNotEmpty) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: SecondaryButton(
                              onPressed: () => Contacto.whatsApp(
                                config.telefono,
                                mensaje: 'Hola, tengo una duda sobre la cotización ${p.folio}.',
                              ),
                              icono: Icons.chat_rounded,
                              texto: 'Preguntar',
                            ),
                          ),
                        ],
                      ],
                    ),
                    arriba: 26,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
