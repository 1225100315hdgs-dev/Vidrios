import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/pieza.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/velo_estado.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../documentos/data/pdf_presupuesto.dart';
import '../../firma/data/firma_repositorio.dart';
import '../../pagos/presentation/pago_tarjetas.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../presupuestos/presentation/escena_cotizacion.dart';
import '../../presupuestos/presentation/tarjeta_cotizacion.dart';
import '../../trabajo/presentation/linea_trabajo.dart';
import '../data/cliente_app_repositorio.dart';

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
    final k = Showroom.of(context);
    final config = ref.watch(configuracionActualProvider);
    final firma = ref.watch(firmaProvider(widget.presupuestoId)).value;

    final asincrono = ref.watch(presupuestoProvider(widget.presupuestoId));
    final p = asincrono.value;
    if (p == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Cotización')),
        body: asincrono.when(
          loading: () => const ListaEsqueleto(),
          // Sin permiso: la borraron o es de otra persona.
          error: (e, _) => e is FirebaseException && e.code == 'permission-denied'
              ? const EstadoVacio(icono: Iconos.sinResultados, titulo: 'Esta cotización ya no está disponible')
              : EstadoVacio(icono: Iconos.sinNube, titulo: Fallo.mensajeDe(e)),
          data: (_) => const EstadoVacio(icono: Iconos.sinResultados, titulo: 'Esta cotización ya no existe'),
        ),
      );
    }
    final estado = p.estadoEfectivo();
    final responder = ClienteAppRepositorio.esperaRespuesta(p);
    final canto = PiezasCotizacion.canto(estado, k);
    Widget margen(Widget w, {double arriba = 26}) => Padding(padding: EdgeInsets.fromLTRB(16, arriba, 16, 0), child: w);

    return Scaffold(
      // La sala llega hasta arriba, detrás del folio.
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: k.pagina.withValues(alpha: 0),
        centerTitle: true,
        title: Text(p.folio, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w500)),
      ),
      body: VeloEstado(
        desde: 30,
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
                  EscenaCotizacion(p, titulo: 'Tu cotización'),
                  if (responder)
                    margen(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          PrimaryButton(
                            key: const Key('cliente_aceptar'),
                            onPressed: _ocupado ? null : () => _aceptar(p),
                            icono: Iconos.listo,
                            texto: 'Aceptar cotización',
                          ),
                          const SizedBox(height: 4),
                          TextButton(
                            key: const Key('cliente_rechazar'),
                            onPressed: _ocupado ? null : () => _rechazar(p),
                            child: const Text('Rechazar'),
                          ),
                        ],
                      ),
                      arriba: 18,
                    ),
                  if (estado == EstadoPresupuesto.vencido)
                    margen(
                      Nota(
                        'Esta cotización ya venció. Pide a la vidriería una actualizada.',
                        tono: k.advertencia,
                        icono: Iconos.sinVisitas,
                      ),
                      arriba: 18,
                    ),
                  if (p.estado == EstadoPresupuesto.aceptado) ...[
                    if (firma == null)
                      margen(
                        SecondaryButton(
                          key: const Key('cliente_firmar'),
                          onPressed: () => context.push(Rutas.clienteFirma(p.id)),
                          icono: Iconos.firma,
                          texto: 'Firmar de conformidad',
                        ),
                        arriba: 20,
                      )
                    else
                      margen(
                        Nota(
                          'Firmada por ${firma.nombre}'
                          '${firma.fecha == null ? '' : ' el ${Fechas.conHora(firma.fecha!)}'}',
                          tono: k.exito,
                          icono: Iconos.verificado,
                        ),
                        arriba: 18,
                      ),
                    margen(PagoClienteCard(presupuesto: p), arriba: 26),
                    margen(SeguimientoTrabajo(presupuesto: p, soloLectura: true)),
                  ],
                  margen(
                    Seccion(
                      titulo: 'Qué incluye',
                      enHoja: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (p.descripcion.isNotEmpty) ...[
                            Text(p.descripcion, style: t.bodyMedium),
                            const SizedBox(height: 12),
                          ],
                          for (final e in p.elementos)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Row(
                                children: [
                                  MuestraPieza(
                                    PiezasCotizacion.vano(
                                      e.anchoCm,
                                      e.altoCm,
                                      p.tipoTrabajo,
                                      nombre: '${e.nombre} ${e.materialNombre}',
                                    ),
                                    luz: canto,
                                    ancho: 64,
                                    alto: 64,
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('${e.cantidad} × ${e.nombre}', style: t.titleSmall),
                                        Text(
                                          '${Numero.medida(e.anchoCm)} × ${Numero.medida(e.altoCm)} cm'
                                          '${e.descripcionMaterial.isEmpty ? '' : ', ${e.descripcionMaterial}'}',
                                          style: t.bodySmall?.copyWith(color: k.tenue),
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
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Column(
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
                            Text(p.condiciones, style: t.bodySmall?.copyWith(color: k.tenue)),
                          ],
                        ],
                      ),
                    ),
                    arriba: 16,
                  ),
                  margen(
                    Row(
                      children: [
                        Expanded(
                          child: SecondaryButton(
                            onPressed: _ocupado ? null : () => _pdf(p, firma),
                            icono: Iconos.pdf,
                            texto: 'PDF',
                          ),
                        ),
                        if (config.telefono.isNotEmpty) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: SecondaryButton(
                              onPressed: () => Avisos.abrir(
                                context,
                                Contacto.whatsApp(
                                  config.telefono,
                                  mensaje: 'Hola, tengo una duda sobre la cotización ${p.folio}.',
                                ),
                              ),
                              icono: Iconos.mensaje,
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
