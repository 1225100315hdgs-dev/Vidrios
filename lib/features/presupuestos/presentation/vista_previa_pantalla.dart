import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/fachada_theme.dart';
import '../../../core/widgets/barra_inferior.dart';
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
    final paginas = <Uint8List>[];
    await for (final pagina in Printing.raster(bytes, dpi: 110)) {
      paginas.add(await pagina.toPng());
    }
    return _Documento(bytes, paginas);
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
            'Para enviarlo pasará a "Pendiente" y ya no se podrá editar '
            '(podrás duplicarlo). ¿Continuar?',
        aceptar: 'Finalizar y enviar',
      );
      if (!ok) return;
      try {
        await repo.cambiarEstado(p, EstadoPresupuesto.pendiente);
        actual = p.copyWith(estado: EstadoPresupuesto.pendiente);
      } catch (e) {
        if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
        return;
      }
    }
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
              onPressed: () => repo.cambiarEstado(enviado, EstadoPresupuesto.enviado),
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
            body: EstadoVacio(icono: Icons.error_rounded, titulo: Fallo.mensajeDe(e)),
          ),
          data: (p) {
            if (p == null) {
              return Scaffold(
                appBar: AppBar(),
                body: const EstadoVacio(icono: Icons.search_off_rounded, titulo: 'El presupuesto no existe'),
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
                      icono: Icons.picture_as_pdf_rounded,
                      titulo: 'No se pudo generar el PDF',
                      mensaje: '${snap.error}',
                    );
                  }
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator(semanticsLabel: 'Generando PDF'));
                  }
                  return InteractiveViewer(
                    maxScale: 4,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      children: [
                        for (var i = 0; i < snap.data!.paginas.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Semantics(
                              label: 'Página ${i + 1} del presupuesto',
                              image: true,
                              // La hoja en su marco, como una ventana.
                              child: Container(
                                clipBehavior: Clip.antiAlias,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Theme.of(context).colorScheme.onSurface, width: 4),
                                ),
                                child: Image.memory(snap.data!.paginas[i]),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
              bottomNavigationBar: _Salidas(
                ocupado: _ocupado,
                opciones: [
                  (
                    Icons.chat_rounded,
                    'WhatsApp',
                    () => _accion(
                      p,
                      (b) => SharePlus.instance.share(ShareParams(text: _mensaje(p), files: [_archivo(p, b)])),
                      esEnvio: true,
                    ),
                  ),
                  (
                    Icons.email_rounded,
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
                    Icons.save_alt_rounded,
                    'Guardar',
                    () => _accion(p, (b) => Printing.sharePdf(bytes: b, filename: PdfPresupuesto.nombreArchivo(p))),
                  ),
                  (
                    Icons.print_rounded,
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
  final List<Uint8List> paginas;
}

/// Franja de tinta con las formas de mandar el PDF. La primera, WhatsApp, es
/// la que más se usa y va encendida.
class _Salidas extends StatelessWidget {
  const _Salidas({required this.ocupado, required this.opciones});
  final bool ocupado;
  final List<(IconData, String, VoidCallback)> opciones;

  @override
  Widget build(BuildContext context) {
    final k = FachadaTheme.of(context);
    final t = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: k.barra,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(BarraInferior.radio)),
      ),
      padding: EdgeInsets.fromLTRB(12, 14, 12, 12 + MediaQuery.viewPaddingOf(context).bottom),
      child: SizedBox(
        height: 78,
        child: ocupado
            ? Center(
                child: CircularProgressIndicator(color: k.luz, semanticsLabel: 'Preparando el PDF'),
              )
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
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: i == 0 ? k.luz : k.sobreBarra.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(17),
                              ),
                              child: Icon(icono, size: 25, color: i == 0 ? k.sobreLuz : k.sobreBarra),
                            ),
                            const SizedBox(height: 6),
                            Text(texto, style: t.labelMedium?.copyWith(color: k.sobreBarra)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
