import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/comunes.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../documentos/data/pdf_presupuesto.dart';
import '../../firma/data/firma_repositorio.dart';
import '../data/presupuestos_repositorio.dart';
import '../domain/presupuesto.dart';
import 'estado_chip.dart';

final _presupuestoProvider = StreamProvider.autoDispose.family<Presupuesto?, String>(
  (ref, id) => ref.watch(presupuestosRepositorioProvider).observar(id),
);

/// Vista previa: muestra las páginas del MISMO PDF que se comparte.
class VistaPreviaPantalla extends ConsumerStatefulWidget {
  const VistaPreviaPantalla({super.key, required this.presupuestoId});
  final String presupuestoId;

  @override
  ConsumerState<VistaPreviaPantalla> createState() => _VistaPreviaState();
}

class _VistaPreviaState extends ConsumerState<VistaPreviaPantalla> {
  String? _version;
  Future<_Documento>? _doc;
  bool _ocupado = false;

  Future<_Documento> _generar(Presupuesto p, String? logo, FirmaCliente? firma) async {
    final bytes = await PdfPresupuesto.generar(
      p,
      logoBase64: logo,
      firmaPng: firma?.png,
      firmante: firma?.nombre,
      fechaFirma: firma?.fecha,
    );
    return _Documento(bytes, _paginas(bytes));
  }

  /// Las hojas como imagen, solo para verlas aquí. Si el teléfono no puede
  /// dibujarlas, el PDF se manda igual.
  static Future<List<Uint8List>> _paginas(Uint8List bytes) async {
    final paginas = <Uint8List>[];
    try {
      await for (final pagina in Printing.raster(bytes, dpi: 110)) {
        paginas.add(await pagina.toPng());
      }
    } catch (_) {}
    return paginas;
  }

  Future<_Documento> _documento(Presupuesto p, String? logo) {
    // La firma del cliente (si existe) también va en el PDF.
    final firma = ref.read(firmaProvider(p.id)).value;
    final v =
        '${p.actualizadoEn.millisecondsSinceEpoch}-${p.estado.valor}-${p.folio}-'
        '${logo?.length}-${firma?.png.length}';
    if (v != _version || _doc == null) {
      _version = v;
      _doc = _generar(p, logo, firma);
    }
    return _doc!;
  }

  String _mensaje(Presupuesto p) =>
      'Hola ${p.clienteNombre}, le compartimos el presupuesto ${p.folio} de '
      '${p.negocio['nombre'] ?? ''} por ${Dinero.formatear(p.totalCentavos)}. '
      'Vigente hasta el ${Fechas.corta(p.vigenteHasta)}.';

  Future<void> _accion(Presupuesto p, Future<void> Function(Uint8List bytes) hacer, {bool esEnvio = false}) async {
    final repo = ref.read(presupuestosRepositorioProvider);
    var actual = p;
    if (esEnvio && p.estado == EstadoPresupuesto.borrador) {
      final ok = await Avisos.confirmar(
        context,
        titulo: 'Finalizar presupuesto',
        mensaje:
            'Queda lista para enviar. Si después hay que cambiarle algo, '
            'ábrela y toca el lápiz.',
        aceptar: 'Finalizar y enviar',
      );
      if (!ok || !mounted) return;
      try {
        await repo.cambiarEstado(p, EstadoPresupuesto.pendiente);
        actual = p.copyWith(estado: EstadoPresupuesto.pendiente);
      } catch (e) {
        if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
        return;
      }
    }
    if (!mounted) return;
    setState(() => _ocupado = true);
    try {
      final config = ref.read(configuracionActualProvider);
      final doc = await _documento(actual, config.logoBase64);
      await hacer(doc.bytes);
      if (!mounted) return;
      if (esEnvio && actual.estado == EstadoPresupuesto.pendiente) {
        final enviado = actual;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('¿Se lo enviaste al cliente?'),
            duration: const Duration(seconds: 8),
            persist: false,
            action: SnackBarAction(
              label: 'Marcar enviado',
              onPressed: () async {
                try {
                  await repo.cambiarEstado(enviado, EstadoPresupuesto.enviado);
                } catch (e) {
                  if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
                }
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  XFile _archivo(Presupuesto p, Uint8List bytes) =>
      XFile.fromData(bytes, name: PdfPresupuesto.nombreArchivo(p), mimeType: 'application/pdf');

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(configuracionActualProvider);
    // Mantiene la firma al día: al llegar, el PDF se vuelve a generar con ella.
    ref.watch(firmaProvider(widget.presupuestoId));
    return ref
        .watch(_presupuestoProvider(widget.presupuestoId))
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
            return Scaffold(
              appBar: AppBar(
                title: Text(p.folio),
                actions: [
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Center(child: EstadoChip(p.estadoEfectivo())),
                  ),
                ],
              ),
              body: FutureBuilder<_Documento>(
                future: _documento(p, config.logoBase64),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return EstadoVacio(
                      icono: Iconos.pdf,
                      titulo: 'No se pudo generar el PDF',
                      mensaje: Fallo.mensajeDe(snap.error!),
                    );
                  }
                  const espera = Center(child: CircularProgressIndicator(semanticsLabel: 'Generando PDF'));
                  if (!snap.hasData) return espera;
                  return FutureBuilder<List<Uint8List>>(
                    future: snap.data!.paginas,
                    builder: (context, hojas) {
                      final paginas = hojas.data;
                      if (paginas == null) return espera;
                      if (paginas.isEmpty) {
                        return const EstadoVacio(
                          icono: Iconos.pdf,
                          titulo: 'Tu PDF está listo',
                          mensaje: 'Este teléfono no puede mostrarlo aquí, pero ya lo puedes mandar.',
                        );
                      }
                      return InteractiveViewer(
                        maxScale: 4,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                          children: [
                            for (var i = 0; i < paginas.length; i++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: Semantics(
                                  label: 'Página ${i + 1} del presupuesto',
                                  image: true,
                                  child: Container(
                                    clipBehavior: Clip.antiAlias,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                      boxShadow: Showroom.of(context).sombraFlotante,
                                    ),
                                    child: Image.memory(paginas[i]),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
              bottomNavigationBar: _Salidas(
                ocupado: _ocupado,
                opciones: [
                  (
                    Iconos.mensaje,
                    'WhatsApp',
                    () => _accion(
                      p,
                      (b) => SharePlus.instance.share(ShareParams(text: _mensaje(p), files: [_archivo(p, b)])),
                      esEnvio: true,
                    ),
                  ),
                  (
                    Iconos.correo,
                    'Correo',
                    () => _accion(
                      p,
                      (b) => SharePlus.instance.share(
                        ShareParams(
                          subject: 'Presupuesto ${p.folio} - ${p.negocio['nombre'] ?? ''}',
                          text: _mensaje(p),
                          files: [_archivo(p, b)],
                        ),
                      ),
                      esEnvio: true,
                    ),
                  ),
                  (
                    Iconos.descargar,
                    'Guardar',
                    () => _accion(p, (b) => Printing.sharePdf(bytes: b, filename: PdfPresupuesto.nombreArchivo(p))),
                  ),
                  (
                    Iconos.imprimir,
                    'Imprimir',
                    () => _accion(
                      p,
                      (b) => Printing.layoutPdf(onLayout: (_) async => b, name: PdfPresupuesto.nombreArchivo(p)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
  }
}

class _Documento {
  const _Documento(this.bytes, this.paginas);
  final Uint8List bytes;
  final Future<List<Uint8List>> paginas;
}

/// Las formas de mandar el PDF, en una hoja pegada abajo. La primera,
/// WhatsApp, es la que más se usa y va destacada.
class _Salidas extends StatelessWidget {
  const _Salidas({required this.ocupado, required this.opciones});
  final bool ocupado;
  final List<(IconData, String, VoidCallback)> opciones;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final k = Showroom.of(context);
    return Container(
      decoration: BoxDecoration(
        color: k.hoja,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: k.noche ? Border(top: BorderSide(color: k.linea)) : null,
        boxShadow: k.noche
            ? null
            : [BoxShadow(color: k.tinta.withValues(alpha: 0.10), blurRadius: 30, offset: const Offset(0, -8))],
      ),
      padding: EdgeInsets.fromLTRB(12, 14, 12, 12 + MediaQuery.viewPaddingOf(context).bottom),
      child: Theme(
        data: AppTheme.enHoja(tema),
        child: SizedBox(
          height: 78,
          child: ocupado
              ? const Center(child: CircularProgressIndicator(semanticsLabel: 'Preparando el PDF'))
              : Row(
                  children: [
                    for (final (i, (icono, texto, accion)) in opciones.indexed)
                      Expanded(
                        child: InkResponse(
                          onTap: accion,
                          radius: 44,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(color: i == 0 ? k.accion : k.suave, shape: BoxShape.circle),
                                child: Icon(icono, size: 21, color: i == 0 ? k.sobreAccion : k.tinta),
                              ),
                              const SizedBox(height: 7),
                              Text(texto, style: tema.textTheme.labelMedium),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}
